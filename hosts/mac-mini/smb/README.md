# Mac mini SMB mount

The Mac mini mounts `smb://diego@linux-mini/linux-mini-srv-data` at
`/Volumes/linux-mini-srv-data`. This is a per-user LaunchAgent for the
`diegoalvarez` graphical session. It starts at login and retries every five
minutes. Portainer does not install it.

## When the monitor reports exit 1

Run these checks in fish on the Mac mini. Confirm the exact server and mount
point before listing the directory. A local directory alone can be misleading.

```fish
set label com.diego.mount-linux-mini-srv-data
set domain gui/(id -u)
launchctl print "$domain/$label" | grep -E 'state =|runs =|last exit code|run interval'
tail -n 20 ~/Library/Logs/$label.log
nc -z -G 3 linux-mini 445
/sbin/mount | grep -F '//diego@linux-mini/linux-mini-srv-data on /Volumes/linux-mini-srv-data (smbfs' && ls /Volumes/linux-mini-srv-data
```

- An idle job with last exit 0 is normal. Expect folders including
  `backups`, `media` and `projects`. Old errors remain in the log.
- If port 445 fails, check name resolution with `dscacheutil -q host -a name linux-mini`,
  then check connectivity and Samba on linux-mini.
- If the agent is missing, check that you are logged in graphically and
  follow the restore steps below.
- If the port is reachable but the mount is missing, run the helper directly.
  It may mount the share. Check the mount table again even on success because
  NetFS can report an existing mount at another path.

```fish
~/.local/bin/mount-linux-mini-srv-data
echo $status
/sbin/mount | grep -F linux-mini
```

For a persistent NetFS error, check the saved SMB account without displaying its password.

```fish
security find-internet-password -s linux-mini -a diego -r 'smb ' | grep -E '"acct"|"path"|"srvr"'
```

Metadata alone cannot confirm that the password works. If credentials are
missing or stale, use Finder's Connect to Server (Cmd-K) with the exact URL
above, sign in as `diego` and select Remember in Keychain. Never put the
password in the URL, shell arguments or plist. Avoid disconnecting an active
share to test authentication.

## Restore or upgrade

Run from this directory in fish with Xcode Command Line Tools installed.
The [plist](com.diego.mount-linux-mini-srv-data.plist) contains absolute
paths for this Mac account. Adjust them first if the home directory changes.
Build and validate before replacing files. Keep a copy of any working pair
before an upgrade.

```fish
set label com.diego.mount-linux-mini-srv-data
set domain gui/(id -u)
set agent ~/Library/LaunchAgents/$label.plist
set helper ~/.local/bin/mount-linux-mini-srv-data
set build (mktemp -d)
plutil -lint $label.plist
/usr/bin/clang -fobjc-arc -framework Foundation -framework NetFS mount.m -o "$build/mount"
```

Continue only if both checks succeeded. These commands replace the helper
and agent and reload the job. They leave existing mounts connected.

```fish
mkdir -p ~/.local/bin ~/Library/LaunchAgents ~/Library/Logs
install -m 755 "$build/mount" "$helper" && install -m 600 $label.plist "$agent"
```

After both installs succeed, load the job and repeat the checks above.

```fish
if launchctl print "$domain/$label" >/dev/null 2>&1
    launchctl bootout "$domain/$label" && launchctl bootstrap "$domain" "$agent"
else
    launchctl bootstrap "$domain" "$agent"
end
```

To roll back, restore the previous helper and plist together and repeat the
reload. The original Finder-based plist on this Mac is at
`~/.local/share/com.diego.mount-linux-mini-srv-data/original.plist`.
Restoring it can bring back the password dialogs.

## Why this works

On 2026-12-15 the old `open -g smb://…` path through Finder reported
`_LSOpenURLsWithCompletionHandler` error `-1712` after repeated prompts.
Re-saving the password alone did not resolve them. The exact cause of the
Finder prompts was never confirmed. The [helper](mount.m) mounted a disconnected
share using NetFS with authentication UI disabled and no password in arguments.
A reboot was not tested.

The agent exits immediately if the expected share is mounted. Otherwise it
tries up to three times, checking TCP 445 before calling NetFS and waiting
five seconds between attempts. It verifies the mount after each call and
exits 1 if the share is still absent. A successful run with an already mounted
share only verifies the existing mount check.
