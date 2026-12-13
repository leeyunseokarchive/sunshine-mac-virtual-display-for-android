# Sunshine Mac Virtual Display for Android

Use your Mac from an Android phone, including a Galaxy Fold or Flip, with [Sunshine](https://github.com/SunshineStream/Sunshine) and [Artemis](https://github.com/ClassicOldSong/moonlight-android) or [Moonlight](https://github.com/moonlight-stream/moonlight-android).

[한국어 README](README.ko.md)

<p>
  <img src="docs/fold-unfolded.jpg" width="49%" alt="Galaxy Z Fold8, unfolded, showing the Mac desktop at 1224x924">
  <img src="docs/fold-folded.jpg" width="49%" alt="The same session on the folded Fold8, propped up on a desk">
</p>

A MacBook Pro at home, used from a Galaxy Z Fold8. Left: unfolded, a 1224×924 Mac desktop made for the Fold's screen. Right: the same session, folded.

<p>
  <a href="docs/demo.mp4?raw=true"><img src="docs/demo-poster.jpg" width="100%" alt="During a session: the whole Mac desktop on the Fold8, used with touch"></a>
</p>

46 seconds of that: connect and the Mac's screens go off with the whole desktop on the phone, disconnect and they come back. Click the picture to download the MP4 (7.4 MB); there is no sound.

## Everything happens on its own

The tools I tried could make a virtual display, but I still had to switch to it, turn the Mac's screens off, and put everything back when I was done. Here you only connect and disconnect.

1. Connect, and the Mac switches to a screen made for your phone. A virtual display with your phone's shape and a readable text size becomes the Mac's only screen. No menu bar app, nothing to click on the Mac.
2. Disconnect, and the Mac goes back to normal. Quit in the app, lose the connection for more than 60 seconds, or have Sunshine crash: the Mac's own screens come back in the same arrangement, with your windows on them.
3. Then the Mac locks and its screens turn off. It doesn't sit at home unlocked with its screens on, and the screens don't use power while nobody is looking at them. The Mac stays awake and on the network, so you can connect again from outside.

The Mac's screens also stay off during the session, so someone near the Mac at home doesn't see what you're doing on your phone.

It is a small add-on for Sunshine on macOS: one helper program and a few shell scripts. Sunshine itself is not modified.

## Why I made this

My setup: a MacBook Pro 14" (M3 Pro) with an external monitor at home, and a Galaxy Z Fold8. When I'm out, I open the Fold and work on the Mac: mostly video editing in Premiere Pro, sometimes other apps. The connection goes through Sunshine on the Mac, Artemis on the phone, and Tailscale between them.

Streaming the Mac as it is did not work well for me:

- The Mac's screens are 16:9 and 16:10, and the Fold's inner screen is close to 4:3. I got black bars and tiny text.
- The Mac's screens stayed on at home and showed whatever I was doing.
- After I disconnected, windows were still where the phone session had put them, and the Mac stayed unlocked.

I tried the existing tools first. Sunshine is working on virtual displays for macOS ([issue #6247](https://github.com/SunshineStream/Sunshine/issues/6247)), but turning off the Mac's own screens, Retina sizes for phones and locking at the end were not part of it when I wrote this. Other virtual display apps either can't turn off the Mac's last real screen or are closed source. So I wrote this for my own use, and I'm sharing it in case your setup looks like mine.

## What it does

![How a session works](docs/flow.png)

| When | What happens |
|---|---|
| You start "Virtual Display" in Artemis | A virtual display with your phone's resolution becomes the only screen. The Mac's screens turn off. Apps move to the virtual display. |
| During the session | Text is sized for a phone held in your hand (see [Text size](#text-size)). You can pick another size in System Settings, and it is used again next time. |
| Connection drops | It waits 60 seconds. Reconnect in time and everything is where you left it. |
| You quit, or the 60 seconds pass, or Sunshine stops | The Mac's screens come back in their old layout, the Mac locks, and the screens turn off. |

## Tested setup

This is the only setup I have tested. If you try it on something else, please share the result in [Issues](../../issues).

| | |
|---|---|
| Mac | MacBook Pro 14" (M3 Pro, 18 GB), macOS 26.6.2, plus a 1920×1080 external monitor |
| Sunshine | 2026.1210.14002 (pre-release) |
| Phone | Galaxy Z Fold8 (SM-F971N), inner screen 2448×1848 |
| Client app | Artemis |
| Stream | HEVC, 2448×1848, 60 fps |
| Network | Tailscale 1.104.7 (outside), home Wi-Fi |
| Result | 1224×924 desktop with Retina text on the Fold's inner screen |

What you need:

- A Mac with Apple silicon. Intel Macs are untested.
- macOS 14 or newer. Only macOS 26 is tested.
- Sunshine newer than 2026.914. With 2026.914, the stable release at the time of writing, a virtual display was not sent to the phone while nothing on it changed (black screen until something moved). The 2026.1210 pre-release works.
- Xcode Command Line Tools, to build the helper (`xcode-select --install`).
- An Android phone or tablet with Artemis or Moonlight. Other Moonlight clients should work the same way, but I have only used Artemis.

## Setup

### 1. Sunshine on the Mac

1. Download Sunshine from the [releases page](https://github.com/SunshineStream/Sunshine/releases). Take a pre-release newer than 2026.914 until a stable release includes the fix.
2. Install and open it. Open the web page it shows (https://localhost:47990) and create a user name and password.
3. macOS asks for Screen Recording and Accessibility permission for Sunshine. Allow both. Without Accessibility, the phone can't control the mouse and keyboard.
4. Keep the Mac on power. On battery, macOS puts the Mac to sleep a minute after the screens turn off, and a sleeping Mac can't be reached. On a MacBook, also turn on System Settings › Battery › Options › "Prevent automatic sleeping on power adapter when the display is off".

### 2. Network (only for use outside your home)

At home, the phone finds the Mac on the same Wi-Fi. For use outside, install [Tailscale](https://tailscale.com/download) on the Mac and the phone and sign in with the same account. Turn on "Launch at login" on the Mac so it is ready after a restart.

### 3. The app on the phone

1. Install Artemis ([GitHub releases](https://github.com/ClassicOldSong/moonlight-android/releases)) or Moonlight (Google Play).
2. Add the Mac. It shows up by itself on the same Wi-Fi; outside, add it by its Tailscale IP address (100.x.x.x).
3. The app shows a PIN. Enter it in Sunshine's web page, under PIN.
4. In the app's settings, set the resolution to your screen's own resolution. The helper builds the desktop from the resolution the app asks for. On a Fold, connect with the phone unfolded.

### 4. This add-on

```sh
git clone https://github.com/leeyunseokarchive/sunshine-mac-virtual-display-for-android.git
cd sunshine-mac-virtual-display-for-android
./install.sh
```

`install.sh` checks your Mac and Sunshine version, builds the helper, copies the scripts to `~/.config/sunshine/virtual-display`, and adds an app called "Virtual Display" to Sunshine. A backup of Sunshine's `apps.json` is kept next to it. It asks three things:

- If Scroll Reverser is installed: quit it during sessions? It would also flip touch scrolling on the phone.
- Lock the Mac when a session ends?
- Restart Sunshine now, so the new app shows up?

### 5. Connect

In Artemis, tap your Mac, then "Virtual Display". To mirror the Mac's normal screens instead, use Sunshine's default "Desktop" app.

## Text size

Sunshine only tells the Mac the phone's resolution, not its physical size. The helper uses the shape of the screen to guess what kind of device it is, then picks a scale that makes text look about as big as on a MacBook at a normal distance.

| Screen shape | Usually | Scale | Example |
|---|---|---|---|
| Near square, under 1.45:1 | Foldable, unfolded | 2× | Fold8 2448×1848 → 1224×924 |
| Long, 1.85:1 or more | Phone, Flip | 2× | 2400×1080 → 1422×640 |
| In between | Tablet | 1.6× | 2560×1600 → 1600×1000 |
| Under 2000 or over 3200 pixels wide | TV, monitor | 1× | 1920×1080 → 1920×1080 |

The short side stays at least 640 points tall, so macOS menus and dialogs fit. That is why a phone in landscape gets a little less than 2×.

If the size doesn't suit you, open System Settings › Displays during a session. You'll see the default, a larger-text size and a more-space size (on a Fold8: 1224×924, 980×740 and 1530×1156). The size you pick is used again the next time the same device connects at the same resolution.

## Settings

`~/.config/sunshine/virtual-display/settings.conf`, used from the next session:

| Setting | Default | |
|---|---|---|
| `GRACE` | `60` | Seconds to wait for a reconnect after the connection drops |
| `END_ACTION` | `lock` | After a session: `lock` (lock and turn the screens off), `sleep`, or `none` |
| `SCROLL_REVERSER` | `off` | `on` quits Scroll Reverser during a session and starts it again afterwards |

## Troubleshooting

The log is `~/.config/sunshine/virtual-display/smvd.log`. Sunshine's own log is `~/.config/sunshine/sunshine.log`.

- **Black screen on the phone until something moves.** Sunshine 2026.914 or older. Install a newer pre-release.
- **"Virtual Display" is not in the app list.** Restart Sunshine, then refresh the list in Artemis.
- **The Mac's screens stayed off.** Run `~/.config/sunshine/virtual-display/smvd-display restore`. This should not happen: the scripts restore the screens when you quit, when the connection drops and when Sunshine stops, and the helper saves the layout before it turns anything off.
- **Can't reach the Mac after a while.** It went to sleep. See step 1.4 in Setup.
- **Scrolling on the phone goes the wrong way.** Set `SCROLL_REVERSER=on`.

## Limits

- It uses private macOS APIs (`CGVirtualDisplay`, `CGSConfigureDisplayEnabled`, `SACLockScreenImmediate`). A macOS update could break it.
- Tested on one Mac and one phone.
- The size is set when you connect. If you fold or unfold during a session, reconnect.
- The Fold's cover screen (1972×1248) looks like a small monitor to the helper, so it gets its native size and small text.
- Not tested yet: unlocking the Mac from the phone after it locked itself. If your phone doesn't show the lock screen, set `END_ACTION=none`.
- Game controllers are not covered.

## Removing it

```sh
./uninstall.sh
```

It ends a session in progress, removes "Virtual Display" from Sunshine (with a backup of `apps.json`) and deletes `~/.config/sunshine/virtual-display`. Nothing else is installed, and nothing runs when you aren't connected.

## Other options

- Sunshine's own virtual display support ([#6247](https://github.com/SunshineStream/Sunshine/issues/6247)). When it covers your needs, use it instead of this.
- [MacVirtualDisplay](https://github.com/Joowonoil/MacVirtualDisplay): a menu bar app with phone profiles. Closed source.

## About this repository

I'm not planning to maintain this actively. Issues are open so people with similar setups can share what works:

- [Report your device](../../issues/new?template=device-report.yml): what worked or didn't on your Mac and phone
- [Describe your setup](../../issues/new?template=my-setup.yml): if you want to try this and aren't sure it fits

Fork it and change whatever you need.

## Credits

- The virtual display code is based on [vdisplay](https://github.com/andrewcoul/vdisplay) by Andrew Coulson (MIT). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- I built this with help from an AI coding assistant (Claude), and tested it on my own Mac and phone.

MIT License
