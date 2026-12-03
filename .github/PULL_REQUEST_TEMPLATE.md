## What does this PR do?

<!-- One sentence -->

## Type

- [ ] Bug fix
- [ ] New feature (device / package / flag)
- [ ] Documentation
- [ ] CI / dependency update

## Scope

- [ ] `zerowrt/build.sh`
- [ ] `zerowrt/scripts/*`
- [ ] `zerowrt/patch/**` (kernel / generic / package patches)
- [ ] `zerowrt/25-config-*`
- [ ] `.github/workflows/**`
- [ ] `docs/**`

## Checklist

- [ ] `bash -n zerowrt/build.sh` and every changed `scripts/*.sh` pass
- [ ] If `.github/workflows/**` changed, the YAML still parses with `yaml.safe_load`
- [ ] If `zerowrt/build.sh` / `zerowrt/scripts/**` changed, remember to **rebuild the `openwrt_caches`
      toolchain cache** (cache content must match the scripts)
- [ ] If a patch changed, state which kernel version it was verified on (this project is **linux 6.12**)
- [ ] No `private-key.pem` or any key material was pasted into this PR

## How it was verified

<!-- Which command ran locally, which CI run, and the result -->
