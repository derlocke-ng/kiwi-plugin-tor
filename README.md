# kiwi-plugin-tor

A [kiwi-proxy](https://github.com/derlocke-ng/kiwi-proxy) provider module: send an
exit — a kiwi-fox browser identity, kiwi-pentesting's tools, a SOCKS5 port on
the host — through the **Tor network**.

Tor already speaks SOCKS5, so this module is just a Tor client in a container,
exposing its SocksPort on the `kf-providers` bridge where a kiwi-proxy gateway can
reach it. Each exit gets its **own circuit** — kiwi-proxy sends a stable
per-exit credential and Tor's `IsolateSOCKSAuth` isolates on it — so two
exits on Tor do not share a circuit.

Free; no account.

> [!NOTE]
> Made with the help of AI (Anthropic's Claude, GitHub Copilot) and tested before every release.
> Mistakes can still happen: please [tell us](https://github.com/derlocke-ng/kiwi-plugin-tor/issues).

## Install

```sh
kiwi install kiwi-plugin-tor          # drops the module into kiwi-proxy's modules dir
kiwi-proxy module setup tor             # builds kiwi-proxy/tor:latest  (or: kiwi-proxy setup)
```

## Use

```sh
kiwi-proxy module list                  # tor should appear
kiwi-proxy module countries tor         # where Tor has exit relays right now, with counts
kiwi-proxy module nodes tor --country se        # the exit relays themselves, fastest first
kiwi-proxy add work --module tor --country de   # an exit: `kiwi-proxy up work`, --expose PORT for the host
kiwi-proxy add research --module tor --country de,se,ch --never hu,tr   # only these, never those
kiwi-fox new work --exit work           # a browser profile on it
kiwi-fox run work

# or bring the provider up yourself, for anything on the bridge that speaks SOCKS5:
kiwi-proxy module up tor --country de
```

Exit countries and relays (`--country de,se`, `--node FINGERPRINT`; the Kiwi Proxy
app has a list with Only and Never per country) are held by Tor (`ExitNodes`): the
exit is one of them, or the circuit fails. `--never` countries are never used as the
exit (`ExcludeExitNodes`), and Kiwi Proxy's Tor preference can block the Five, Nine
or Fourteen Eyes for every Tor exit. Omit them all to let Tor choose.

That preference can also keep the group's countries out of every position of a
circuit, entry and middle relays too (`ExcludeNodes`). Tor then builds no circuit to
a website through them. To reach an onion service it may still use one, because the
service chose those relays, not you. Kiwi Proxy 0.29 has a switch to forbid that too
(`StrictNodes`); most onion services then cannot be reached. Until 0.6.0 this module
always wrote `StrictNodes`, which is why onion services failed with a group blocked
for every relay. Each selection runs its own Tor; exits made with
`--lease de` or one `--country` by earlier versions mean the same as before.

## How it fits

```
Tor client container ── kf-providers bridge ── kiwi-proxy gateway ── browser (joins gateway netns)
  SocksPort 0.0.0.0:9050                        permits only <tor-ip>:9050
  IsolateSOCKSAuth (per-exit circuits)          forwarder adds the per-exit token
```

The container runs unprivileged (`cap-drop all`, `no-new-privileges`); the torrc
and data directory live on a tmpfs and nothing is persisted. A shared Tor
container serves every exit on the same exit country and is torn down once no
running gateway still uses it.

See kiwi-proxy's [docs/plugin-system.md](https://github.com/derlocke-ng/kiwi-proxy/blob/main/docs/plugin-system.md)
for the provider contract.

## Development

```sh
make setup && make test     # needs a kiwi-proxy checkout beside this repo (or KIWI_PROXY_SRC)
make lint
```

## License

GPL-3.0-or-later — see [LICENSE](LICENSE).
