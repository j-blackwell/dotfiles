#!/usr/bin/env bash
# Pick a URL from a tmux pane's scrollback and open it with xdg-open.
# Catches plain http(s) URLs and OSC 8 hyperlinks, whose URL is hidden behind a label (Claude Code's
# markdown links); those are listed as "label → url". Most recent first, each URL once.
#
# Usage: tmux_open_url.sh <pane_id>
set -uo pipefail

pane=$1

# -e keeps escape sequences, which is where OSC 8 hyperlinks carry their URL.
choices=$(
    tmux capture-pane -J -e -p -S -1000 -t "$pane" |
        perl -ne '
            chomp;
            s/\e\[[0-9;:?]*[A-Za-z]//g;    # drop colours and other CSI sequences, keep OSC 8
            my $st = qr/(?:\e\\|\a)/;
            while (/\e\]8;[^;\e\a]*;([^\e\a]*)$st(.*?)(?:\e\]8;[^;\e\a]*;$st|$)|(https?:\/\/[^\s<>"\x27`|{}\[\]\e]+)/g) {
                my ($url, $label) = defined $3 ? ($3, "") : ($1, $2);
                if (defined $3) {
                    $url =~ s/[.,;:!?]+$//;
                    $url =~ s/\)+$// unless $url =~ /\(/;
                }
                next unless $url =~ m{^https?://};
                $label =~ s/\e\][^\a\e]*$st//g;
                $label =~ s/^\s+|\s+$//g;
                my $show = ($label eq "" || $label eq $url) ? $url : "$label → $url";
                print "$show\t$url\n";
            }
        ' |
        tac |
        awk -F'\t' '!seen[$2]++'
)

[[ -z $choices ]] && { tmux display-message "no urls found in pane"; exit 0; }

pick=$(fzf-tmux -d20 --delimiter=$'\t' --with-nth=1 <<<"$choices") || exit 0
xdg-open "${pick#*$'\t'}" >/dev/null 2>&1
