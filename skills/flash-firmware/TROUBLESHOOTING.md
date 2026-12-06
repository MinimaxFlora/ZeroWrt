# Troubleshooting

Symptom first. If the symptom is not here, collect `VERIFY.md` output and the exact command that
failed before guessing.

| Symptom | Cause | Fix |
| --- | --- | --- |
| Machine does not boot after writing | wrong boot mode or an ISO-mode write | re-flash with the other file (`-efi` vs `combined`); on Windows use **DD mode**, not ISO mode |
| Boots to a GRUB/BIOS message, no LuCI | image written to a partition, or the stick was not flushed | re-write to the whole disk and `sync`; check `lsblk` shows the USB as a disk |
| UEFI VM stops at `BdsDxe: No bootable option or device was found` | Secure Boot keys are enrolled in the EFI disk (`pre-enrolled-keys=1`) | recreate the EFI disk with `pre-enrolled-keys=0`; on ESXi uncheck Secure Boot |
| PVE VM boots to an EFI shell or a blank disk | the EFI disk (`disk-0`) was attached instead of the imported disk (`disk-1`) | read `qm config <vmid>` and attach the volume `qm importdisk` printed |
| ESXi: no bootable device, or the imported disk is not detected | BIOS firmware with an `-efi` image, Secure Boot on, or a SCSI controller without a driver | set EFI firmware, disable Secure Boot, attach the VMDK to a SATA controller |
| VM boots but has no internet | one NIC only, or WAN attached to the LAN bridge | add a second NIC on the uplink bridge; check `ip route` inside the guest |
| LuCI loads, OTA page is all "—" and says "OTA backend not responding" | `/usr/bin/ota` is not executable (`0644`) | `chmod 755 /usr/bin/ota`, then `ota info`; the image build must ship it as `100755` |
| `ota check` says `newer: false` although a newer build exists | stale index entry, or a device key without the newest entry | compare the *Device key* with <https://ota.tatalvpai.vip/ota.json>; wait a few minutes after a build |
| `no firmware for this device in the index` | the device key is not published | wait for the index refresh, or set the key under OTA → Configuration (`uci set ota.@ota[0].device='x86_64'`) |
| `unknown_version` | neither side has `build_date` and versions are not comparable | re-check with a current index; do not flash blind |
| Download stalls or fails | GitHub throughput | set the accelerator under OTA → Configuration (default `https://gh-proxy.tatalvpai.vip`) |
| `index URL is not https` | `api_url` not https and `allow_insecure` off | fix `api_url`; do not enable `allow_insecure` on untrusted networks |
| `ota apply` returns an error but the box still reboots and upgrades | older plugin blocked the call while sysupgrade ran | wait for reboot, then `chmod 755 /usr/bin/ota` if the page is broken; newer builds detach properly |
| Disk still small after flashing | overlay not expanded | System → DiskMan → select root partition → *Expand* → reboot, or `cfdisk` + `resize2fs` |
| Settings gone after an upgrade | flashed with `--keep 0` / `sysupgrade -n` | restore a `sysupgrade -b` archive, or re-configure; next time use `--keep 1` |
| `apk update` signature error | key mismatch or a half-downloaded index | re-check `/etc/apk/keys/public-key.pem` exists; `apk update` again from a clean cache |
| `apk add` cannot find a kmod | firmware kernel differs from the kmods directory | `grep '^kernel=' /etc/apk/world` must equal the `<kernel>` in the kmods URL |

## Escalation data

When asking for help, include:

- the exact command and its full output
- `VERIFY.md` block output
- for OTA: `ota check` JSON, the device key, and the index URL
- for writes: `lsblk -o NAME,SIZE,MODEL` or `Get-Disk` of the target, and the image file name
- for VMs: `qm config <vmid>` (PVE) or the VM hardware list (ESXi), plus the image name
