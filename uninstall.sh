#!/bin/sh
# Stops the bar and removes its service. Your settings in ~/.config/baaaar stay.
systemctl --user disable --now baaaar.service
rm -f "$HOME/.local/bin/baaaar"
rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/baaaar.service"
systemctl --user daemon-reload
