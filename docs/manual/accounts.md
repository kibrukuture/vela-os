# Accounts and the lock screen

## Accounts

`vela-os/desktop/lib/accounts.vela`:

- `Account` = name, salt, SHA-256 password hash, home.
- `createAccount` salts and hashes the password.
- `authenticate(users, name, password)` returns the index or -1.
- `login`/`logout` track the active user; `activeUser` resolves it.
- `saveAccounts`/`loadAccounts` persist to
  `/data/etc-vela/accounts.conf` (the data disk survives reboots).

An empty system gets a default `vela` / `vela` account at desktop startup.

## The lock screen

`vela-os/desktop/lib/lockscreen.vela` holds a `LockState` (locked, power menu,
selection, password buffer, failure flag). `typePassword` and `deletePassword`
edit the buffer, `attemptUnlock(accepted)` unlocks or records a failure, and the
power menu offers lock, restart and shutdown.

`F3` locks the desktop. While locked, typed text goes to the password buffer
and Enter authenticates it; there is no bypass.

## Verifying

```sh
bun run vela/src/cli.ts run vela-os/desktop/tests/accounts_test.vela
vela-os/desktop/render-test.sh   # lock screen example
```
