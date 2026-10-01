# Third-party filter attribution

AdGuard Base Filter, maintained by AdGuard and contributors:
https://github.com/AdguardTeam/AdguardFilters
https://filters.adtidy.org/extension/ublock/filters/2.txt

Filter-derived CSS selectors and bounded promoted-label matching rules are
licensed under GNU GPL version 3; the full license is included in LICENSE.
The bundled filtered snapshot was obtained on 1 October 2026. The app also
retrieves this list directly over HTTPS on launch (at most once per day)
and when the user chooses Update online filters.

This repository is distributed under GPL-3.0. It is an independent client,
not a Pinterest product. Pinterest names and website content belong to their
respective owners. The Pinterest icon is the image supplied by the user for this personal project.

The app intentionally does not import downloaded scriptlets or rewrite
Pinterest API JSON. Only Pinterest-scoped compatible cosmetic selectors and
bounded literal promoted-label patterns are translated. All excluded-host
cosmetic rules and unsupported syntax are skipped. The upstream href-only
&epik selector is omitted because hiding the source link itself can affect
ordinary Pinterest pins.
