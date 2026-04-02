# Onsen

静岡県清水の温泉ページから「男湯」の最新混雑情報を取得するコマンドです。

## Usage

```bash
cd onsen
mix onsen.crowd
```

オプション:

```bash
mix onsen.crowd --url https://onsen.nifty.com/shimizu-shizuoka-onsen/onsen006015/
mix onsen.crowd --raw
```

## Build As Command

```bash
cd onsen
mix escript.build
./onsen
./onsen --raw
```

PATH の通った場所に置けば通常コマンドとして使えます。

```bash
install -m 755 ./onsen ~/.local/bin/onsen
onsen --raw
```
# 監視例

```bash
watch -n 300 onsen
```