# pop-os-watchdog

En enkel connectivity watchdog för Linux-maskiner som ska vara alltid online och nåbara via Tailscale. Rebootar maskinen automatiskt om både internet och Tailscale-koordinatorn varit onåbara i mer än 15 minuter.

## Bakgrund

Skapad för att lösa ett återkommande problem där en headless Linux-server (Pop!_OS) tappade Tailscale-anslutning efter några dygns drift, vilket gjorde maskinen onåbar vid resor utan möjlighet att fysiskt starta om den.

Watchdog-tjänsten kör var 5:e minut och kontrollerar två endpoints:

- `1.1.1.1` — generell internetanslutning
- `100.100.100.100` — Tailscales MagicDNS-adress (svarar bara om Tailscale fungerar)

Om båda misslyckas startas en timer. Om isoleringen fortsätter i mer än 15 minuter rebootas maskinen.

## Installation

```bash
git clone https://github.com//connectivity-watchdog.git
cd connectivity-watchdog
./install.sh
```

Verifiera att den körs:

```bash
systemctl list-timers connectivity-watchdog.timer
systemctl status connectivity-watchdog.timer
```

## Avinstallation

```bash
./uninstall.sh
```

## Konfiguration

Tröskelvärdet `THRESHOLD=900` (sekunder) i `connectivity-watchdog.sh` styr hur länge isolering ska pågå innan reboot. Höj till `1800` (30 min) om du har en internetleverantör med ofta förekommande naturliga avbrott.

Intervallet mellan kontroller styrs av `OnUnitActiveSec=5min` i `connectivity-watchdog.timer`.

## Hur du kollar historik

Skriptet loggar till systemd-journalen under taggen `watchdog`.

**Se all watchdog-aktivitet:**

```bash
journalctl -t watchdog
```

**Räkna antal watchdog-triggade reboots senaste 30 dagarna:**

```bash
journalctl -t watchdog --since "30 days ago" | grep -c rebooting
```

**Se de senaste händelserna:**

```bash
journalctl -t watchdog --since "7 days ago"
```

En typisk logg från en watchdog-triggad reboot ser ut så här:

```
03:14:22 watchdog: Connectivity lost — starting timer
03:29:25 watchdog: No connectivity for 903s — rebooting
03:31:08 watchdog: Watchdog active after boot (uptime 312s)
```

Raden "Watchdog active after boot" skrivs bara när skriptets första körning efter boot sker (uptime < 600 sekunder), vilket gör att du enkelt kan skilja boot-bekräftelser från vanliga schemalagda körningar.

## Felsökning

**Verifiera att timern är aktiv:**

```bash
systemctl status connectivity-watchdog.timer
```

Ska visa `active (waiting)`.

**Kör skriptet manuellt:**

```bash
sudo /usr/local/bin/connectivity-watchdog.sh
```

Vid normal anslutning loggar det ingenting. Vid bruten anslutning loggas "Connectivity lost".

**Testa reboot-grenen utan att faktiskt reboota:**

Sänk `THRESHOLD` temporärt till `60` i skriptet och ersätt `/sbin/reboot` med `logger -t watchdog "WOULD REBOOT NOW"`. Blockera sedan båda endpoints med iptables:

```bash
sudo iptables -I OUTPUT -d 1.1.1.1 -j DROP
sudo iptables -I OUTPUT -d 100.100.100.100 -j DROP
```

Vänta några minuter och kontrollera loggen. Återställ iptables och skriptet efteråt.

## Filer

| Sökväg | Beskrivning |
|--------|-------------|
| `/usr/local/bin/connectivity-watchdog.sh` | Själva watchdog-skriptet |
| `/etc/systemd/system/connectivity-watchdog.service` | Systemd-tjänst som kör skriptet |
| `/etc/systemd/system/connectivity-watchdog.timer` | Systemd-timer som triggar var 5:e minut |
| `/var/run/connectivity-fail` | Temporär flagga som markerar när isolering började (rensas vid boot) |

## Krav

- Linux med systemd
- Tailscale installerat och anslutet
- Root-rättigheter för installation
- Hårdvara som kan reboota självständigt (alla normala maskiner)

## Licens

MIT
