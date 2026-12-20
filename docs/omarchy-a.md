# X VPN on Omarchy A (Apple A8 / ARM64)

This installation path targets Omarchy A on the iPad mini 4. It is a Linux ARM64 installation, not an iPadOS application.

## 1. Build artifact

Use the ARM64 AppImage produced by the Linux ARM64 job:

`XVPN-aarch64.AppImage`

The CI build patches the AppImage's WebKitGTK runtime paths and bundles the tray libraries needed by the supported Linux desktop layouts. Do not use the x86_64 AppImage on the iPad.

## 2. Install for the current user

From the repository checkout:

```bash
chmod +x scripts/install-omarchy-a.sh
./scripts/install-omarchy-a.sh /path/to/XVPN-aarch64.AppImage
```

The installer verifies that the file is ARM64, copies it to `~/.local/opt/x-vpn/`, installs the application icon, and creates a desktop launcher. It does not write into system directories and does not require root.

The launcher sets `APPIMAGE_EXTRACT_AND_RUN=1`; this avoids requiring FUSE at launch.

## 3. TUN requirements and privilege model

TUN mode needs:

- `pkexec` from Polkit and a working graphical Polkit authentication agent.
- `ip` from `iproute2`.
- `nft` from `nftables`, or `iptables` as the supported fallback.

The helper requests administrator authentication through `pkexec`. This implementation does not add a setuid bit, passwordless sudo rule, wildcard sudoers entry, or permanent root service.

If the authentication prompt does not appear, check that a Polkit authentication agent is running in the Omarchy session. Do not work around a missing agent by granting passwordless root access.

## 4. Network and firewall behavior

- TUN mode applies the saved kill-switch preference after the TUN interface and routes are established.
- The Linux IPv6 block uses routes tagged with protocol number `186`; cleanup deletes only routes carrying that tag.
- Dynamic IPv4 bypass routes use the same private route protocol and are added without replacing existing routes.
- The helper checks the physical default gateway periodically. When Wi-Fi reconnects or the gateway changes, it removes its own tagged bypass routes and adds them through the newly observed gateway.
- If the physical default route is temporarily hidden by the TUN default route, the helper retains the last known physical gateway instead of treating the temporary absence as a new gateway.
- Firewall cleanup is ownership-aware: the helper only removes its nftables/iptables kill-switch state when its marker says that it successfully installed that state.

This monitoring improves recovery after Wi-Fi changes and suspend/resume, but it does not prove that every Wi-Fi chipset, firmware, or sleep transition on the iPad mini 4 preserves the TUN device. Device-level testing remains required.

## 5. Diagnostics

Run these commands while the VPN is disconnected:

```bash
ip -4 route show proto 186
ip -6 route show proto 186
sudo nft list table inet xvpn_ks
```

The first two commands should normally show no X VPN-owned routes after a clean disconnect. The nftables command may report that the table does not exist when the nftables backend is not active or the kill switch is off.

If the helper was forcibly killed, the next application startup checks the boot-scoped recovery marker and requests administrator permission to clean up stale state. Do not manually delete routes or firewall rules while an X VPN session is active.

## 6. Verification still required on the iPad

Before treating this build as device-ready, test all of the following on the actual iPad mini 4:

1. Connect and disconnect repeatedly with the kill switch enabled.
2. Connect, disable Wi-Fi, re-enable Wi-Fi, and verify that the engine reconnects or reports a clear failure without leaking traffic.
3. Suspend the tablet while connected, resume it, and verify the VPN path and DNS.
4. Force-close the app and confirm that the helper restores routes and DNS.
5. Confirm that the kill switch blocks non-tunnel traffic when the proxy engine exits unexpectedly.
6. Confirm that the LAN remains reachable only as intended by the kill-switch policy.

A successful ARM64 compile is not a substitute for these tests.
