#!/usr/bin/env node
// Maintainer tool only; generated files require Bash, not Node.js.
import { readFileSync, writeFileSync, mkdirSync, chmodSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
function generate(read,write){
 const strip=s=>s.replace(/^#![^\n]*\n/,"").replace(/^set -Eeuo pipefail\n/m,"").replace(/^[ \t]*(?:script_dir|post_install_dir|module_core|dir)=\$\([^\n]*BASH_SOURCE[^\n]*\)\n/gm,"").replace(/^[ \t]*# shellcheck source(?:-path)?=[^\n]*\n/gm,"").replace(/^[ \t]*source "\$(?:script_dir|post_install_dir|module_core|dir|PENGUIN_CORE)[^\n]*"\n/gm,"").trim();
 const part=p=>`# ---- ${p} ----\n${strip(read(p))}\n`;
 const core=["logging","validation","distro","packages","backup"].map(n=>part(`core/${n}.sh`)).join("\n"),mod=part("core/module.sh"),repos=part("scripts/post-install/repositories.sh");
 const header="#!/usr/bin/env bash\n# Penguin Scripts — generated standalone file; see tools/generate-standalone.mjs.\n"+read("LICENSE").trim().split("\n").map(l=>l?"# "+l:"#").join("\n")+"\nset -Eeuo pipefail\n\n";
 const guard=`\nstandalone_target() {
    detect_distro
    case "$DISTRO_ID:$DISTRO_VERSION:$ARCHITECTURE" in
        debian:13:x86_64|ubuntu:26.04:x86_64|fedora:45:x86_64) ;;
        *) die 3 "Unsupported target: $DISTRO_ID $DISTRO_VERSION $ARCHITECTURE (Debian 13, Ubuntu 26.04, Fedora 45 x86_64 only)." ;;
    esac
}\n`;
 const emit=(p,b)=>{if(/^\s*source\s+["']?\$(?!release_file)/m.test(b)||/BASH_SOURCE/.test(b))throw Error("Unresolved project dependency: "+p);write("standalone/"+p,header+b.trimEnd()+"\n");};
 for(const d of ["debian","ubuntu","fedora"]){
   const post=part("scripts/post-install/post-install.sh").replace("Usage: penguin.sh --run auto|debian|ubuntu|fedora [OPTIONS]","Usage: "+d+".sh [OPTIONS]").replace("./penguin.sh --run auto","./"+d+".sh").replace("./penguin.sh --run ubuntu","./"+d+".sh");
   emit(`post-install/${d}.sh`,core+"\n"+repos+"\n"+post+"\n"+part(`scripts/post-install/${d}.sh`));
 }
 const opt=`args=()
if [[ \${1:-} == --dry-run ]]; then args+=(--dry-run); shift; fi
`;
 const help=(usage,lines,defaultHelp=false)=>`if [[ \${1:${defaultHelp?"---help":"-"}} == --help || \${1:-} == -h ]]; then
    printf '%s\\n' '${usage}' ${lines.map(l=>"'"+l+"'").join(" ")}
    exit 0
fi
`;
 const fixed=(target,kind)=>{
   const svc=kind==="services", config=svc&&["bind","kea"].includes(target);
   return opt+help(`Usage: ${target}.sh [--dry-run] [ACTION]${config?" [CONFIG]":""}`,["Actions: "+(svc?"plan, install, status, check, start, stop":"plan, install, status, start, stop, health"),"Default: install (confirmation required).","Review local configuration before starting services."])+(config?"(( $# <= 2 )) || die 2 'Too many arguments.'\nif (( $# == 2 )); then [[ $1 == check ]] || die 2 'CONFIG is only for check.'; fi\n":"(( $# <= 1 )) || die 2 'Too many arguments.'\n")+`standalone_target
chosen=\${1:-install}
if (( $# )); then shift; fi
set -- "\${args[@]}" "$chosen" '${target}' "$@"
\n`;
 };
 for(const s of ["openssh","nginx","apache","samba","nfs","bind","kea","mariadb","postgresql","docker","podman"])
   emit(`services/${s}.sh`,core+"\n"+mod+guard+fixed(s,"services")+part("scripts/services/manage.sh"));
 for(const s of ["prometheus","node-exporter","grafana","zabbix-agent","zabbix-server"])
   emit(`monitoring/${s}.sh`,core+"\n"+mod+"\n"+repos+guard+fixed(s,"monitoring")+part("scripts/monitoring/manage.sh"));
 emit("monitoring/zabbix.sh",core+"\n"+mod+"\n"+repos+guard+opt+help("Usage: zabbix.sh [--dry-run] [agent|server] [plan|install|status|start|stop|health]",["Default: agent install (confirmation required)."])+`role=\${1:-agent}
if (( $# )); then shift; fi
case $role in agent|server) ;; *) die 2 'Choose agent or server.' ;; esac
(( $# <= 1 )) || die 2 'Too many arguments.'
standalone_target
set -- "\${args[@]}" "\${1:-install}" "zabbix-$role"
\n`+part("scripts/monitoring/manage.sh"));
 for(const s of ["wireguard","tailscale"]){
   emit(`networking/${s}.sh`,core+"\n"+mod+"\n"+repos+guard+opt+help(`Usage: ${s}.sh [--dry-run] [ACTION] [ARGS]`,["Actions: "+(s==="wireguard"?"install, status, up IFACE, down IFACE":"install, status, up, down"),"Default: install (confirmation required)."])+`standalone_target
chosen=\${1:-install}
if (( $# )); then shift; fi
case $chosen in install|status|up|down) ;; *) die 2 'Unknown action. Use --help.' ;; esac
set -- "\${args[@]}" "${s}-$chosen" "$@"
\n`+part("scripts/networking/manage.sh"));
 }
 emit("security/fail2ban.sh",core+"\n"+mod+guard+opt+help("Usage: fail2ban.sh [--dry-run] [install|status|ssh]",["Default: install (confirmation required).","ssh stages an SSH jail; activation is manual."])+`(( $# <= 1 )) || die 2 'Too many arguments.'
standalone_target
case \${1:-install} in
    install) set -- "\${args[@]}" install fail2ban ;;
    status) set -- "\${args[@]}" fail2ban-status ;;
    ssh) set -- "\${args[@]}" fail2ban-ssh ;;
    *) die 2 'Unknown action. Use --help.' ;;
esac
\n`+part("scripts/security/manage.sh"));
 emit("security/firewall.sh",core+"\n"+mod+guard+opt+help("Usage: firewall.sh [--dry-run] ACTION [ARGS]",["install nftables|firewalld|ufw","nft-status | nft-apply ABSOLUTE_RULESET","firewalld-status | firewalld-port ZONE PORT/PROTOCOL add|remove","ufw-status | ufw-port allow|deny PORT/PROTOCOL","Choose one firewall manager. Changes may interrupt connectivity."],true)+`standalone_target
case $1 in
    install) (( $# == 2 )) || die 2 'Select one firewall manager.'; case $2 in nftables|firewalld|ufw) ;; *) die 2 'Unknown firewall manager.' ;; esac ;;
    nft-status|nft-apply|firewalld-status|firewalld-port|ufw-status|ufw-port) ;;
    *) die 2 'Unknown firewall action. Use --help.' ;;
esac
set -- "\${args[@]}" "$@"
\n`+part("scripts/security/manage.sh"));
 for(const [p,cli,extra] of [["administration/manage.sh","admin",false],["networking/manage.sh","network",true],["security/manage.sh","security",false],["diagnostics/report.sh","diagnostics",false]]){
   const pre=cli==="diagnostics"?"":guard+`if [[ \${1:---help} != --help && \${1:-} != -h && ! ( \${1:-} == --dry-run && ( \${2:---help} == --help || \${2:-} == -h ) ) ]]; then standalone_target; fi\n\n`;
   emit(p,core+"\n"+mod+(extra?"\n"+repos:"")+pre+part("scripts/"+p).replace("Usage: penguin.sh --run "+cli,"Usage: "+p.split("/").pop()));
 }
}
const check = process.argv.slice(2).includes('--check');
generate(p => readFileSync(resolve(root,p),'utf8'), (p,s) => {
  const path = resolve(root,p);
  if (check) { if (readFileSync(path,'utf8') !== s) throw Error('Outdated: '+p); return; }
  mkdirSync(dirname(path), {recursive:true});
  writeFileSync(path,s); chmodSync(path,0o755);
});
