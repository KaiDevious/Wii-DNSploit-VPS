#!/usr/bin/env python3
"""Check DNS resolution and TCP reachability for a host and port."""

from __future__ import annotations

import argparse
import socket
import sys


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Resolve a hostname and test TCP connectivity."
    )
    parser.add_argument("host", help="Hostname or IP address to test")
    parser.add_argument("port", type=int, help="TCP port (1-65535)")
    parser.add_argument(
        "--timeout", type=float, default=5.0,
        help="Per-address connection timeout in seconds (default: 5)",
    )
    args = parser.parse_args()

    if not 1 <= args.port <= 65535:
        parser.error("port must be between 1 and 65535")
    if args.timeout <= 0:
        parser.error("timeout must be greater than zero")

    try:
        addresses = socket.getaddrinfo(
            args.host, args.port, type=socket.SOCK_STREAM
        )
    except socket.gaierror as exc:
        print(f"DNS/hostname resolution failed for {args.host}: {exc}", file=sys.stderr)
        return 2

    # Keep one attempt per unique address family/address pair.
    unique = {}
    for family, socktype, proto, _canonname, sockaddr in addresses:
        unique[(family, sockaddr)] = (family, socktype, proto, sockaddr)

    failures = []
    for family, socktype, proto, sockaddr in unique.values():
        address = sockaddr[0]
        print(f"Resolved: {args.host} -> {address}")
        try:
            with socket.socket(family, socktype, proto) as sock:
                sock.settimeout(args.timeout)
                sock.connect(sockaddr)
            print(f"PASS: TCP connection to {address}:{args.port} succeeded.")
            return 0
        except OSError as exc:
            failures.append(f"{address}: {exc}")

    print(
        f"FAIL: TCP port {args.port} was unreachable on all resolved addresses.",
        file=sys.stderr,
    )
    for failure in failures:
        print(f"  {failure}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
