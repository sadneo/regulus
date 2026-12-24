#!/usr/bin/env bash
# -n: only Babel has passwordless sudo for llama-cpp; never wait on a prompt from a keybind.
sudo -n systemctl stop llama-cpp
systemctl suspend || sudo -n systemctl start llama-cpp
