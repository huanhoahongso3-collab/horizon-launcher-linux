# horizon-launcher-linux

Automated weekly repackager for [`SSIT2051/horizon-new-crack-`](https://github.com/SSIT2051/horizon-new-crack-) Linux `x86_64` releases into:

- **Debian package (`.deb`)** — attached to GitHub Releases and pushed to Gemfury APT (`dhp5621`)
- **AppImage (`.AppImage`)** — attached to GitHub Releases

## Install via APT (Gemfury)

```bash
echo "deb [trusted=yes] https://apt.fury.io/dhp5621/ /" | sudo tee /etc/apt/sources.list.d/fury-dhp5621.list
sudo apt update
sudo apt install horizon-launcher
```

## Install via GitHub Releases

Download `horizon-launcher_<version>_amd64.deb` or `horizon-launcher-linux-x86_64.AppImage` from the [Releases](../../releases) page.

```bash
# .deb
sudo apt install ./horizon-launcher_<version>_amd64.deb

# AppImage
chmod +x horizon-launcher-linux-x86_64.AppImage
./horizon-launcher-linux-x86_64.AppImage
```

## Automation

The GitHub Actions workflow runs every **Monday at 03:00 UTC** and can also be triggered manually via **Actions → Repackage Horizon Launcher (Linux x86_64) → Run workflow**.

Required repository secret:
- `FURY_PUSH_TOKEN` — Gemfury push token for `push.fury.io/dhp5621/`
