#!/bin/sh
# kiwi-proxy tor provider — a Tor client exposing SOCKS5 on 0.0.0.0:9050, reachable
# on the providers bridge at this container's address. IsolateSOCKSAuth turns the
# per-profile credentials the gateway forwarder sends into per-profile circuits.
set -eu

DATA=/tmp/tor-data
TORRC=/tmp/torrc
mkdir -p "$DATA"

{
    # IsolateSOCKSAuth turns the per-profile credentials the gateway forwarder
    # sends into per-profile circuits; with the forwarder in passthrough mode it
    # also gives Tor Browser a circuit per first-party site. KeepAliveIsolateSOCKSAuth
    # keeps a site's circuit alive while it still has open streams (past the usual
    # MaxCircuitDirtiness), and ExtendedErrors maps .onion failures to the SOCKS5
    # reply codes the forwarder relays back. Both match Tor Browser's own
    # extensions.torlauncher.socks_port_flags.
    echo "SocksPort 0.0.0.0:9050 IsolateSOCKSAuth IsolateClientAddr KeepAliveIsolateSOCKSAuth ExtendedErrors"
    echo "DataDirectory $DATA"
    echo "ClientOnly 1"
    echo "Log notice stdout"
    # Where the exit may leave. Only these countries ({de}) and relays ($FP);
    # never these countries, which win over the first list in Tor. Tor holds to
    # both lists by itself. StrictNodes is not written for them: it only
    # concerns ExcludeNodes below, and until 0.6.0 writing it here made that
    # list strict whenever an exit had an Only list too.
    if [ -n "${KF_TOR_EXIT_NODES:-}" ]; then
        echo "ExitNodes ${KF_TOR_EXIT_NODES}"
    elif [ -n "${KF_TOR_EXIT_COUNTRY:-}" ]; then
        # an older kiwi-proxy: one country
        echo "ExitNodes {${KF_TOR_EXIT_COUNTRY}}"
    fi
    if [ -n "${KF_TOR_EXCLUDE_EXIT_NODES:-}" ]; then
        echo "ExcludeExitNodes ${KF_TOR_EXCLUDE_EXIT_NODES}"
    fi
    # No relay of a circuit in these countries (entry, middle, exit). Tor keeps
    # to that for the circuits it builds to websites. It may still use such a
    # relay where it has no choice of its own: to reach an onion service, whose
    # directory, introduction and rendezvous relays the service picked. With
    # StrictNodes it refuses those too, and most onion services cannot be
    # reached (with the Fourteen Eyes excluded: 1 of 5 tried, against 4 of 5
    # without). So strict only when asked for.
    if [ -n "${KF_TOR_EXCLUDE_NODES:-}" ]; then
        echo "ExcludeNodes ${KF_TOR_EXCLUDE_NODES}"
        if [ "${KF_TOR_STRICT_NODES:-0}" = 1 ]; then
            echo "StrictNodes 1"
        fi
    fi
    # Tor's monitor (nyx, `kiwi-proxy nyx EXIT`) inside this container only: the
    # control port listens on the container's own loopback, with a cookie.
    echo "ControlPort 127.0.0.1:9051"
    echo "CookieAuthentication 1"
    # A Tor exit for Tor Browser: a control port on the providers bridge for its
    # gateway's filter (New Identity, the circuit display, onion-site keys),
    # password-protected; nothing else is let through that filter.
    if [ -n "${KF_TOR_CONTROL_PASSWORD:-}" ]; then
        echo "ControlPort 0.0.0.0:9052"
        echo "HashedControlPassword $(tor --quiet --hash-password "$KF_TOR_CONTROL_PASSWORD" | tail -1)"
    fi
} > "$TORRC"

exec tor -f "$TORRC"
