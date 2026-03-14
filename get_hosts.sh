#!/usr/bin/env bash
set -ueo pipefail

: '
Configure your way to get host ip(s) where. Castellan expects the ips
stored in: `/tmp/servers`

Using the following format:
```
# production
192.168.1.10
192.168.1.11

# staging
10.0.0.5
```
'

cat > /tmp/servers << EOF
192.168.100.1
192.168.100.2
192.168.100.3
192.168.100.4
192.168.100.5
192.168.100.6
EOF

