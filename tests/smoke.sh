#!/bin/sh
set -eu
image="${1:?image required}"
[ "$(docker image inspect --format '{{.Config.User}}' "$image")" = "1000:1000" ]
[ "$(docker run --rm --network none --read-only "$image" node --version)" = "v24.24.0" ]
[ "$(docker run --rm --network none --read-only "$image" pnpm --version)" = "10.30.3" ]
docker run --rm --network none --read-only "$image" node -e 'const assert=require("node:assert"),fs=require("node:fs"),crypto=require("node:crypto"); assert.equal(crypto.createHash("sha256").update(fs.readFileSync("/usr/share/licenses/node/node-LICENSE")).digest("hex"),"0d3371e921ea91519c5fb046f169eb2fb3ac3a9cee53d06a7e87604425dc491b"); assert.ok(fs.statSync("/usr/local/lib/pnpm/LICENSE").size>0); assert.ok(fs.statSync("/usr/share/licenses/hhf-node/LICENSE").size>0)'
[ "$(docker run --rm --network none --read-only "$image" node -p 'process.getuid()+":"+process.getgid()')" = "1000:1000" ]
docker run --rm --network none --read-only "$image" node -e 'const assert=require("node:assert"); assert.equal(require("node:crypto").createHash("sha256").update("HHF").digest("hex").length,64)'
if docker run --rm --network none --read-only "$image"; then echo "missing application incorrectly succeeded" >&2; exit 1; fi

# Exercise the actual main.js and package.json startup dispatch. Named volumes
# are test-only and removed with these exact containers; no host bind needed.
work=$(mktemp -d)
main_id=''
pkg_id=''
cleanup() {
  [ -z "$main_id" ] || docker rm -f -v "$main_id" >/dev/null
  [ -z "$pkg_id" ] || docker rm -f -v "$pkg_id" >/dev/null
  rm -f "$work/main.js" "$work/package.json" "$work/pnpm-lock.yaml" "$work/start.js"
  rmdir "$work"
}
trap cleanup EXIT
printf 'console.log("MAIN_ENTRY_OK")\n' > "$work/main.js"
main_id=$(docker create --network none --read-only -v /node/var "$image")
docker cp "$work/main.js" "$main_id:/node/var/main.js"
[ "$(docker start -a "$main_id")" = MAIN_ENTRY_OK ]
printf '{"name":"hhf-smoke","version":"1.0.0","scripts":{"start":"node start.js"}}\n' > "$work/package.json"
printf "lockfileVersion: '9.0'\nsettings:\n  autoInstallPeers: true\n  excludeLinksFromLockfile: false\nimporters:\n  .: {}\n" > "$work/pnpm-lock.yaml"
pkg_id=$(docker create --network none --read-only -v /node/var --tmpfs /node/run:uid=1000,gid=1000 --tmpfs /tmp:mode=1777 "$image")
printf 'console.log(987654)\n' > "$work/start.js"
docker cp "$work/start.js" "$pkg_id:/node/var/start.js"
docker cp "$work/package.json" "$pkg_id:/node/var/package.json"
docker cp "$work/pnpm-lock.yaml" "$pkg_id:/node/var/pnpm-lock.yaml"
docker start -a "$pkg_id" | grep -x '987654'
[ "$(docker inspect --format '{{.State.ExitCode}}' "$pkg_id")" = 0 ]
