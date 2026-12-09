#!/bin/bash
# Installs the course tools at the versions the labs were tested with,
# and keeps your keys safe if the workspace is ever rebuilt.
set -e
COSIGN=3.1.4
JQ=1.8.2

echo "==> Installing git, a C compiler, make and Python"
sudo apt-get update -qq
sudo apt-get install -y -qq git build-essential make python3 curl ca-certificates >/dev/null

echo "==> Installing jq $JQ"
if sudo curl -fsSL -o /usr/local/bin/jq "https://github.com/jqlang/jq/releases/download/jq-$JQ/jq-linux-amd64"; then
  sudo chmod +x /usr/local/bin/jq
else
  echo "    jq $JQ download failed; using Ubuntu's jq instead"
  sudo apt-get install -y -qq jq >/dev/null
fi

echo "==> Installing cosign $COSIGN"
curl -fsSLo /tmp/cosign.deb "https://github.com/sigstore/cosign/releases/download/v$COSIGN/cosign_${COSIGN}_amd64.deb"
sudo dpkg -i /tmp/cosign.deb >/dev/null && rm -f /tmp/cosign.deb

# Codespaces only keeps /workspaces when a workspace is rebuilt. Point the folders the labs
# use for keys and installed files there, so the lesson commands work unchanged and survive a rebuild.
echo "==> Making key folders that survive a rebuild"
KEEP=/workspaces/.course-keep
sudo mkdir -p "$KEEP/ssh" "$KEEP/vsa-keys" "$KEEP/slsa-course"
sudo chown -R "$(id -u):$(id -g)" "$KEEP"; chmod 700 "$KEEP/ssh" "$KEEP/vsa-keys"
if [ ! -e ~/.ssh ] || [ -z "$(ls -A ~/.ssh 2>/dev/null)" ]; then
  rm -rf ~/.ssh && ln -s "$KEEP/ssh" ~/.ssh
else
  for f in slsa_signing slsa_signing.pub; do [ -e ~/.ssh/$f ] || ln -s "$KEEP/ssh/$f" ~/.ssh/$f; done
fi
[ -e ~/vsa-keys ] || ln -s "$KEEP/vsa-keys" ~/vsa-keys
[ -e ~/slsa-course ] || ln -s "$KEEP/slsa-course" ~/slsa-course

# Codespaces signs gh in with a limited token that can't change repository settings.
# The labs need your own sign-in (gh auth login in Module 0), so stop that token taking priority.
grep -q 'SLSA course' ~/.bashrc || cat >> ~/.bashrc <<'RC'

# SLSA course: use your own GitHub sign-in (gh auth login), not the Codespaces token
unset GITHUB_TOKEN
RC

echo ""
echo "==> Done. Your tools:"
echo "    $(gh --version | head -1)"
echo "    $(jq --version)"
echo "    $(cosign version 2>/dev/null | grep -i '^GitVersion' || cosign version 2>&1 | head -1)"
echo "    $(cc --version | head -1)"
echo ""
echo "Next: open a new terminal and carry on with 'Sign in to GitHub' in Module 0."
