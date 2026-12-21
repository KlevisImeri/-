#!/bin/bash
set -e

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

cp -rf "$DOTFILES_DIR/.git" ~/.git

for item in "$DOTFILES_DIR"/* "$DOTFILES_DIR"/.*; do
    basename=$(basename "$item")
    [[ "$basename" == "." || "$basename" == ".." || "$basename" == ".git" ]] && continue
    cp -rf "$item" ~/"$basename"
done

sudo dnf update

sudo dnf install -y \
    git \
    git-crypt \
    chromium-browser \
    firefox \
    pip \
    age \
    flameshot \
    adb \
    pactl \
    python3 \
    udisks2 \
    udiskie \
    fd-find \
    ripgrep \
    jq \
    https://github.com/KlevisImeri/git-sync-submodule-refs/releases/latest/download/git-sync-submodule-refs.x86_64.rpm

echo "Starting Docker installation."
sudo dnf remove -y docker \
    docker-client \
    docker-client-latest \
    docker-common \
    docker-latest \
    docker-latest-logrotate \
    docker-logrotate \
    docker-selinux \
    docker-engine-selinux \
    docker-engine \
    moby-engine \
    docker-cli

sudo dnf config-manager addrepo --overwrite --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo

sudo dnf install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin
sudo systemctl enable --now docker
sudo docker run hello-world
echo "Docker installation complete!"
echo "To not use sudo for docker add:
sudo usermod -aG docker $USER
sudo reboot
"

pip install pulsemixer

echo "Generate a GitHub PAT: https://github.com/settings/tokens/new"
while [[ -z "$GH_PAT" ]]; do
  read -rsp "GitHub PAT (cannot be empty): " GH_PAT
  echo
done

rm -rf "$HOME/.ssh"
echo "Initializing .ssh submodule..."
# Temporarily rewrite git@github.com: -> https://<PAT>@github.com/ for this command only,
# so the PAT is never written to .git/config or .gitmodules.
git -C "$HOME" -c "url.https://${GH_PAT}@github.com/.insteadOf=git@github.com:" \
  submodule update --init .ssh
chmod 700 "$HOME/.ssh"

"$HOME/.ssh/setup.sh"

eval "$(ssh-agent)" && ssh-add "$HOME/.ssh/id_ed25519" 2>/dev/null
unset GH_PAT

git -C "$HOME" remote set-url origin git@github.com:KlevisImeri/-.git

for path in $(git -C "$HOME" submodule status | awk '{print $2}'); do
  [ "$path" = ".ssh" ] && continue
  rm -rf "$HOME/$path"
done

echo "Initializing remaining submodules..."
git -C "$HOME" submodule update --init

git -C "$HOME" submodule foreach '
  git checkout main
  if [ "$path" != ".ssh" ] && [ -x ./setup.sh ]; then
    ./setup.sh
  fi
'

source ~/.bashrc



