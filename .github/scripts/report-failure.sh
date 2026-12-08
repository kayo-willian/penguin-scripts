#!/usr/bin/env bash
set -euo pipefail
case ${1:-} in
    compatibility) title='CI failure on main (compatibility)' ;;
    service-vms) title='CI failure on main (service VMs)' ;;
    *) exit 2 ;;
esac
issue=$(gh api --paginate "repos/$GITHUB_REPOSITORY/issues?state=open&per_page=100" \
    --jq '.[] | select(has("pull_request") | not) | [.title, .number] | @tsv' |
    awk -F '\t' -v title="$title" '$1 == title && !seen++ {print $2}')
body="The checks failed for commit $GITHUB_SHA. See $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID for logs."
if [[ -z $issue ]]; then
    gh issue create --repo "$GITHUB_REPOSITORY" --title "$title" --body "$body"
else
    gh issue comment "$issue" --repo "$GITHUB_REPOSITORY" --body "$body"
fi
