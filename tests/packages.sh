#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cargo package --all-features --allow-dirty --locked --offline --target-dir "$tmp/target"
npm pack --pack-destination "$tmp"
cd "$tmp"
if tar tzf target/package/mac-permission-guide-*.crate | grep -E '/(node_modules|target|react|tests)/'; then
  exit 1
fi
tar xzf target/package/mac-permission-guide-*.crate
crate=$(echo mac-permission-guide-*/)
mkdir src
cp "${crate}examples/status.rs" src/main.rs
cat > Cargo.toml <<TOML
[package]
name = "consumer"
version = "0.0.0"
edition = "2021"

[dependencies]
mac-permission-guide = { path = "$crate", features = ["accessibility", "input-monitoring", "full-disk-access"] }
TOML
cargo run --offline
echo '{"name":"consumer","type":"module","private":true}' > package.json
npm install --no-audit --no-fund --prefer-offline ./mac-permission-guide-react-*.tgz react@18 react-dom@18 @types/react@18 @types/react-dom@18 typescript@5 vite@7
cat > demo.tsx <<'TSX'
import * as React from 'react'
import { createRoot } from 'react-dom/client'
import { PermissionRow, usePermissionGuide, type PermissionAdapter } from 'mac-permission-guide-react'
const adapter: PermissionAdapter = {
  status: async () => 'required',
  openSettings: async () => 'guiding',
}
export function Demo() {
  return <PermissionRow guide={usePermissionGuide(adapter)} permission="inputMonitoring" />
}
createRoot(document.body.appendChild(document.createElement('div'))).render(<Demo />)
TSX
echo '<script type="module" src="/demo.tsx"></script>' > index.html
node_modules/.bin/tsc --strict --noEmit --module nodenext --target es2020 --jsx react-jsx demo.tsx
node_modules/.bin/vite build
grep -q mpg-row dist/assets/*.css
grep -q mpg-action dist/assets/*.js
