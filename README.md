# discourse-steam-login

Anmeldung und Registrierung in Discourse mit einem **Steam-Konto**.

- Button „Mit Steam anmelden“ im Anmelde- und Registrierungsdialog
- Steam-Name und Profilbild werden übernommen (mit Steam Web API Key)
- Bestehende Konten können Steam unter *Einstellungen → Konto → Verknüpfte Konten*
  nachträglich verbinden und wieder trennen
- Box **„Gerade auf Steam“** in der linken Seitenleiste: zeigt angemeldeten Nutzern, wer
  mit verknüpftem Steam-Konto gerade auf Steam online ist (grüner Rand = spielt gerade,
  Tooltip mit Spielname, Klick öffnet das Steam-Profil)
- Kein zusätzliches Gem nötig: Steam-OpenID wird direkt im Plugin umgesetzt, jede
  Anmeldung wird bei Steam selbst gegengeprüft

## Installation (Docker)

In `containers/app.yml` unter `hooks -> after_code -> cmd`:

    - git clone https://github.com/0eiki0/steamauth.git

Danach `./launcher rebuild app`.

## Einrichtung

1. **Steam Web API Key** erstellen: https://steamcommunity.com/dev/apikey
   (als Domain eure Forum-Domain eintragen). Der Key ist optional – ohne ihn klappt die
   Anmeldung, aber Name und Profilbild werden nicht übernommen.
2. Admin → Plugins → **discourse-steam-login**:
   - `steam login enabled` aktivieren
   - `steam web api key` eintragen
   - `steam login import avatar`: Steam-Profilbild bei der Registrierung übernehmen

## Gut zu wissen

- **E-Mail-Adresse:** Steam gibt keine E-Mail-Adresse heraus. Neue Nutzer tragen sie bei der
  ersten Anmeldung selbst ein und bestätigen sie wie gewohnt.
- **Profilbild:** Das Steam-Bild wird nur übernommen, wenn noch kein eigenes Bild gesetzt ist.
  Wer lieber seinen Minecraft-Kopf möchte, kann ihn danach wie gewohnt übernehmen.
- Die Anmeldung läuft über `https://steamcommunity.com/openid/login`. Jede Antwort wird
  direkt bei Steam bestätigt; manipulierte, fremde oder veraltete Antworten werden abgelehnt.

- **„Gerade auf Steam“:** Benötigt den Steam Web API Key. Der Status wird alle 2 Minuten
  bei Steam abgefragt (gesammelt für alle Nutzer, 100 pro Anfrage). Angezeigt wird nur, wer
  sein Steam-Konto verknüpft hat und auf Steam nicht „Unsichtbar“/„Offline“ ist. Wer in
  Discourse seine Anwesenheit verbirgt, erscheint ebenfalls nicht. Ist niemand online,
  wird die Box ausgeblendet.

## Einstellungen

| Einstellung | Beschreibung |
|---|---|
| `steam_login_enabled` | Steam-Anmeldung ein/aus |
| `steam_web_api_key` | Steam Web API Key (geheim) für Name und Profilbild |
| `steam_login_import_avatar` | Steam-Profilbild bei der Registrierung übernehmen |
| `steam_online_box_enabled` | Box „Gerade auf Steam“ in der Seitenleiste anzeigen |
| `steam_online_box_max_users` | Maximale Anzahl Profilbilder in der Box (Rest als „+N“) |
