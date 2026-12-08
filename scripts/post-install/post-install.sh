#!/usr/bin/env bash

post_install_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

# shellcheck source=SCRIPTDIR/../../core/common.sh
source "$post_install_dir/../../core/common.sh"
# shellcheck source=SCRIPTDIR/repositories.sh
source "$post_install_dir/repositories.sh"

declare -A catalog
categories=(essential administration networking development security desktop multimedia virtualization containers flatpak)
flatpaks=(cc.arduino.IDE2 com.discordapp.Discord com.mattjakeman.ExtensionManager md.obsidian.Obsidian org.nickvision.tubeconverter)

post_usage() {
    cat <<'HELP'
Usage: penguin.sh --run auto|debian|ubuntu|fedora [OPTIONS]

  --profile desktop|server|custom   Select a preset or choose categories
  --category NAME                   Add a custom category (repeatable)
  --repo NAME                       Opt into an integration (repeatable)
  --upgrade                         Include a system package upgrade
  --dry-run                         Print the plan without running installs
  -h, --help                        Show this help

Categories: essential, administration, networking, development, security,
            desktop, multimedia, virtualization, containers, flatpak
Integrations: docker, tailscale, vscode, mullvad, rpmfusion (Fedora only).
The flatpak category opts into Flathub for the current user.
With no profile or categories, the installer prompts for a profile.
Examples:
  ./penguin.sh --run auto --profile server --dry-run
  ./penguin.sh --run ubuntu --category development --repo vscode
HELP
}

select_category() {
    local name=$1
    case $name in
        essential|administration|networking|development|security|desktop|multimedia|virtualization|containers|flatpak)
            selected[$name]=1 ;;
        *) die 2 "Unknown category: $name" ;;
    esac
}

select_repository() {
    local name=$1
    case $name in
        docker|tailscale|vscode|mullvad|rpmfusion) repos[$name]=1 ;;
        *) die 2 "Unknown repository: $name" ;;
    esac
}

post_install() {
    local target=$1 version=$2
    shift 2
    local profile='' dry_run=0 upgrade=0 name
    local -A selected=() repos=()
    local -a words=() packages=() chosen=()

    while (( $# )); do
        case $1 in
            -h|--help) post_usage; return ;;
            --dry-run) dry_run=1; shift ;;
            --upgrade) upgrade=1; shift ;;
            --profile|--category|--repo)
                if (( $# < 2 )) || [[ -z $2 || $2 == -* ]]; then
                    die 2 "Missing value for $1."
                fi
                case $1 in
                    --profile) profile=$2 ;;
                    --category) select_category "$2" ;;
                    --repo) select_repository "$2" ;;
                esac
                shift 2 ;;
            *) die 2 "Unknown installer option: $1" ;;
        esac
    done

    if [[ -z $profile && ${#selected[@]} != 0 ]]; then
        profile=custom
    fi
    if [[ -z $profile ]]; then
        printf 'Profile (desktop, server, custom; Enter to cancel): ' >&2
        IFS= read -r profile && [[ -n $profile ]] || return 0
    fi
    if [[ $profile != custom && ${#selected[@]} != 0 ]]; then
        die 2 'Use the custom profile to select categories individually.'
    fi
    case $profile in
        desktop)
            for name in essential administration networking development security desktop multimedia; do
                select_category "$name"
            done ;;
        server)
            for name in essential administration networking; do select_category "$name"; done
            [[ ! ${repos[vscode]+yes} && ! ${repos[mullvad]+yes} && ! ${repos[rpmfusion]+yes} ]] ||
                die 2 'The server profile does not allow graphical repository integrations.'
            ;;
        custom)
            if (( ${#selected[@]} == 0 )); then
                printf 'Categories: %s\n' "${categories[*]}" >&2
                printf 'Enter space-separated categories (Enter to cancel): ' >&2
                read -r -a words && (( ${#words[@]} )) || return 0
                for name in "${words[@]}"; do select_category "$name"; done
            fi ;;
        *) die 2 "Unknown profile: $profile" ;;
    esac

    require_commands uname
    detect_distro
    [[ $DISTRO_ID == "$target" && $DISTRO_VERSION == "$version" && $ARCHITECTURE == x86_64 ]] ||
        die 3 "This module targets $target $version on x86_64 only (detected $DISTRO_ID $DISTRO_VERSION $ARCHITECTURE)."
    if [[ ${repos[rpmfusion]+yes} ]]; then
        [[ $target == fedora ]] || die 2 'RPM Fusion is only available through the Fedora module.'
        [[ ${selected[multimedia]+yes} || ${selected[virtualization]+yes} ]] ||
            die 2 'RPM Fusion requires the multimedia or virtualization category.'
    fi
    for name in "${categories[@]}"; do
        [[ ${selected[$name]+yes} ]] || continue
        chosen+=("$name")
        if [[ $name == flatpak ]]; then
            packages+=(flatpak)
        else
            read -r -a words <<< "${catalog[$name]}"
            packages+=("${words[@]}")
        fi
    done

    printf 'Target: %s %s (%s)\nProfile: %s\nCategories: %s\n' \
        "$DISTRO_ID" "$DISTRO_VERSION" "$ARCHITECTURE" "$profile" "${chosen[*]}"
    for name in rpmfusion docker tailscale vscode mullvad; do
        [[ ${repos[$name]+yes} ]] || continue
        printf 'Opt-in repository: %s\n' "$name"
        if [[ $name == rpmfusion ]]; then
            printf 'RPM Fusion release: %s\n' "$(rpmfusion_base_url free)"
        fi
        read -r -a words <<< "$(repository_packages "$name")"
        packages+=("${words[@]}")
    done
    printf 'System packages: %s\n' "${packages[*]}"
    if [[ ${selected[flatpak]+yes} ]]; then
        printf 'User Flathub applications: %s\n' "${flatpaks[*]}"
    fi
    if (( upgrade )); then
        printf 'System upgrade: requested\n'
    fi
    if (( dry_run )); then
        printf 'Dry run: no changes made.\n'
        return
    fi

    require_regular_user
    confirm 'Refresh package metadata and apply this installation plan?' || { log INFO 'Installation canceled.'; return 0; }
    if (( upgrade )); then
        confirm 'Upgrade installed system packages as well?' ||
            { log INFO 'Installation canceled.'; return 0; }
    fi
    if [[ ${repos[rpmfusion]+yes} ]]; then
        confirm 'Enable RPM Fusion and add third-party codecs or drivers? Review conflicts before accepting the package transaction.' ||
            { log INFO 'Installation canceled.'; return 0; }
    fi
    select_package_manager
    sudo -v
    if (( ${#repos[@]} )); then
        configure_repositories
    fi
    update_package_index
    if (( upgrade )); then upgrade_packages; fi
    local -a install_options=()
    if [[ $profile == server ]]; then
        case $PACKAGE_MANAGER in
            apt-get) install_options+=(--no-install-recommends) ;;
            dnf) install_options+=(--setopt=install_weak_deps=False) ;;
        esac
    fi
    # Keep the package manager's transaction prompt enabled.
    install_packages "${install_options[@]}" "${packages[@]}"
    if [[ ${selected[flatpak]+yes} ]]; then
        install_user_flatpaks "${flatpaks[@]}"
    fi
}
