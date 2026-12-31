# HHF Node
Node 24.24.0 and pnpm 10.30.3, nonroot and without shell. Build with `docker build -f arch.dockerfile --build-arg BASE_IMAGE=<approved distroless digest> --build-arg GO_IMAGE=<approved Go digest> -t hhf-node:local .`. Mount your app at /node/var. Run main.js directly, or package.json with a committed pnpm-lock.yaml; the entrypoint installs frozen dependencies with scripts disabled and starts the app. Explicit commands: node and pnpm. See PROVENANCE.md. Acceptance: `bash tests/smoke.sh hhf-node:local`.

Node’s exact signed-release combined LICENSE is included on all architectures. See [provenance and publication holds](PROVENANCE.md); the recipe is not a clearance to redistribute every dependency.

Same-repository pull requests to main run secretless native AMD64 and ARM64 checks against the exact PR head, using the factory's pinned and separately smoke-tested Distroless and Go foundations. The artifacts contain only non-publishable checks and logs. Central promotion must independently revalidate merged recipe commits and all release gates.
