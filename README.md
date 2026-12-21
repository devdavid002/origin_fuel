# Origin Fuel – modern fuel system for FiveM (ESX)

![Origin Fuel](docs/preview.jpg)

**Ingyenes, nyílt forráskódú üzemanyagrendszer ESX Legacy szerverekhez, OFP+ hűségprogrammal és OriginOS telefon integrációval.**
**Free, open-source fuel system for ESX Legacy servers with the OFP+ loyalty program and OriginOS phone integration.**

Made by **Origin Shop (FIVEM READY SCRIPT)** · License: MIT · [Discord](https://discord.gg/GVmRFkWT42)

[Magyar](#magyar) · [English](#english)

---

## Magyar

### Funkciók

- **Üzemanyagtípusok:** Benzin 95, Prémium 100, dízel és elektromos töltés, járműosztály és modell alapján
- **Valósághű tankolás:** pisztoly a kézben, tömlő a kúthoz kötve, élő kijelző literrel és fizetendő összeggel
- **Rossz üzemanyag:** dízelbe benzin (és fordítva) – a motor akadozik, időnként leáll és lassan károsodik
- **Fogyasztás:** járműosztályonként eltérő, a motor fordulatszámától függ
- **Fizetés:** készpénz, bankkártya vagy telefon (Origin Pay)
- **OFP+ hűségprogram:** pont minden liter után, beváltható tankoláskor, szintek kedvezménnyel (Alap, Ezüst, Arany, Platina)
- **Kutanként eltérő árak:** a városban mindig van olcsóbb és drágább kút
- **Benzinkanna:** megvásárolható a kúton, bárhol tankolhatsz vele
- **OriginOS app:** kutak távolsággal és árakkal, útvonal, OFP+ kártya, tankolási előzmények
- **Pisztoly-szerkesztő:** `/fuelnozzle` – élőben állíthatod, hogyan áll a pisztoly a karakter kezében
- **LegacyFuel-kompatibilis:** a `LegacyFuel` exportokat használó scriptek módosítás nélkül működnek
- **GitHub frissítésfigyelő:** a konzol és az adminok telefonja jelzi, ha új verzió jelent meg

### Követelmények

- [es_extended](https://github.com/esx-framework/esx_core) (ESX Legacy)
- [oxmysql](https://github.com/overextended/oxmysql)
- OneSync
- Ajánlott: [origin_phone](https://github.com/devdavid002/origin_phone) (Origin Fuel app, fizetés telefonnal)

### Telepítés

1. Töltsd le a legfrissebb kiadást a [Releases](https://github.com/devdavid002/origin_fuel/releases) oldalról, és nevezd át a mappát `origin_fuel`-ra.
2. Másold a `resources` mappába.
3. Írd a `server.cfg`-be az ESX, az oxmysql és az `origin_phone` után:
   ```
   ensure origin_fuel
   ```
4. Ha eddig LegacyFuelt használtál, töröld vagy kapcsold ki – az Origin Fuel átveszi a helyét.
5. Indítsd újra a szervert. Az adatbázis táblákat a script magától létrehozza.

### Fontosabb beállítások (`config.lua`)

| Beállítás | Leírás |
|---|---|
| `Config.Fuels` | Üzemanyagok, alapárak (literenként / kWh-nként), színek |
| `Config.PriceVariance` | Mennyivel térhet el egy kút ára az alapártól (0.06 = ±6%) |
| `Config.FlowRate`, `Config.ChargeRate` | Tankolás és töltés sebessége |
| `Config.UseRope`, `Config.RopeLength` | Tömlő a kút és a pisztoly között |
| `Config.Nozzle`, `Config.Poses` | A pisztoly helyzete a kézben (`/fuelnozzle`) |
| `Config.GlobalConsumption`, `Config.Classes` | Fogyasztás és tankméret járműosztályonként |
| `Config.DieselClasses`, `Config.DieselModels`, `Config.ElectricModels` | Melyik jármű mit tankol |
| `Config.Points` | OFP+ pontok, pontérték, szintek és kedvezmények |
| `Config.Jerrycan` | Benzinkanna ára és mérete |
| `Config.Stations`, `Config.Blip` | Kutak helye és jelölése a térképen |
| `Config.Phone` | A telefon resource neve (alap: `origin_phone`) |
| `Config.GitHub` | Frissítésfigyelő (repó, gyakoriság, admin értesítés) |

### Parancsok

| Parancs | Leírás |
|---|---|
| `/fuelnozzle` | Pisztoly-szerkesztő: nyilak, PgUp/PgDn, Shift a forgatáshoz, G kezet vált, 1–4 póz, Enter kiírja a config sort |
| `fuelversion` | (szerver konzol) Frissítés ellenőrzése azonnal |

### Exportok

```lua
exports.origin_fuel:GetFuel(vehicle)
exports.origin_fuel:SetFuel(vehicle, liters)
exports.origin_fuel:GetFuelType(vehicle)
exports.origin_fuel:GetTank(vehicle)
exports.origin_fuel:ClearBadFuel(vehicle)

exports.origin_fuel:GetStations()
exports.origin_fuel:GetFuels()
exports.origin_fuel:GetPrice(stationIndex, fuel)
exports.origin_fuel:GetMember(identifier)
exports.origin_fuel:GetHistory(identifier, limit)
exports.origin_fuel:GetVehicleStats(plate)
exports.origin_fuel:AddPoints(identifier, amount)
exports.origin_fuel:GetVersion()
```

---

## English

### Features

- **Fuel types:** Petrol 95, Premium 100, diesel and EV charging, based on vehicle class and model
- **Realistic refuelling:** nozzle in hand, hose attached to the pump, live display with litres and amount due
- **Wrong fuel:** petrol in a diesel (and vice versa) – the engine stutters, stalls now and then and slowly takes damage
- **Consumption:** varies by vehicle class and engine RPM
- **Payment:** cash, bank card or phone (Origin Pay)
- **OFP+ loyalty program:** points for every litre, redeemable at the pump, tiers with discounts (Basic, Silver, Gold, Platinum)
- **Per-station prices:** there's always a cheaper and a pricier station in town
- **Jerry can:** buy one at the pump and refuel anywhere
- **OriginOS app:** stations with distance and prices, directions, OFP+ card, refuel history
- **Nozzle editor:** `/fuelnozzle` – adjust how the nozzle sits in the character's hand, live
- **LegacyFuel compatible:** scripts using the `LegacyFuel` exports work without changes
- **GitHub update watcher:** the console and admins' phones show when a new version is out

### Requirements

- [es_extended](https://github.com/esx-framework/esx_core) (ESX Legacy)
- [oxmysql](https://github.com/overextended/oxmysql)
- OneSync
- Recommended: [origin_phone](https://github.com/devdavid002/origin_phone) (Origin Fuel app, phone payments)

### Installation

1. Download the latest version from [Releases](https://github.com/devdavid002/origin_fuel/releases) and rename the folder to `origin_fuel`.
2. Copy it into `resources`.
3. Add to `server.cfg` after ESX, oxmysql and `origin_phone`:
   ```
   ensure origin_fuel
   ```
4. If you used LegacyFuel, remove or disable it – Origin Fuel replaces it.
5. Restart the server. Database tables are created automatically.

### Main settings (`config.lua`)

| Setting | Description |
|---|---|
| `Config.Fuels` | Fuel types, base prices (per litre / kWh), colours |
| `Config.PriceVariance` | How much a station's price may differ from the base (0.06 = ±6%) |
| `Config.FlowRate`, `Config.ChargeRate` | Refuelling and charging speed |
| `Config.UseRope`, `Config.RopeLength` | Hose between the pump and the nozzle |
| `Config.Nozzle`, `Config.Poses` | Nozzle position in the hand (`/fuelnozzle`) |
| `Config.GlobalConsumption`, `Config.Classes` | Consumption and tank size per vehicle class |
| `Config.DieselClasses`, `Config.DieselModels`, `Config.ElectricModels` | Which vehicle uses which fuel |
| `Config.Points` | OFP+ points, point value, tiers and discounts |
| `Config.Jerrycan` | Jerry can price and size |
| `Config.Stations`, `Config.Blip` | Station locations and map blips |
| `Config.Phone` | Phone resource name (default: `origin_phone`) |
| `Config.GitHub` | Update watcher (repo, interval, admin notification) |

The interface language is Hungarian. Labels live in `config.lua` and `html/app.js` if you want to translate them.

### Commands

| Command | Description |
|---|---|
| `/fuelnozzle` | Nozzle editor: arrows, PgUp/PgDn, Shift to rotate, G to switch hand, 1–4 pose, Enter prints the config line |
| `fuelversion` | (server console) Check for updates now |

### Exports

```lua
exports.origin_fuel:GetFuel(vehicle)
exports.origin_fuel:SetFuel(vehicle, liters)
exports.origin_fuel:GetFuelType(vehicle)
exports.origin_fuel:GetTank(vehicle)
exports.origin_fuel:ClearBadFuel(vehicle)

exports.origin_fuel:GetStations()
exports.origin_fuel:GetFuels()
exports.origin_fuel:GetPrice(stationIndex, fuel)
exports.origin_fuel:GetMember(identifier)
exports.origin_fuel:GetHistory(identifier, limit)
exports.origin_fuel:GetVehicleStats(plate)
exports.origin_fuel:AddPoints(identifier, amount)
exports.origin_fuel:GetVersion()
```

---

## License

MIT © 2026 Origin Shop (FIVEM READY SCRIPT). Free to use, modify and share – please keep the copyright notice.
