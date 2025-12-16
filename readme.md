# ハッシュ化 JavaScript 配信とキャッシュ制御の設計整理レポート

## 1. 背景・課題

Web アプリケーションにおいて、JavaScript の更新が反映されない問題は、  
ブラウザキャッシュや CDN キャッシュが原因で頻発する。

特に以下の課題があった。

- JS を更新しても、利用者側で古いコードが使われることがある
- HTML を毎回書き換える運用は避けたい
- JS ファイル名はビルドごとに変わる（ハッシュ化前提）
- IIS 環境で、ビルドツール（webpack 等）は使わずに運用したい

---

## 2. 採用した構成概要

最終的に、以下の構成を採用した。

```
site-root/
├─ index.html        （固定）
├─ loader.js         （固定）
└─ assets/
   ├─ manifest.json  （毎回更新）
   └─ <hash>.js      （ハッシュ化済みJS、毎回変わる）
```

### 役割分担

- **index.html**

  - 固定ファイル
  - loader.js を読み込むだけ

- **loader.js**

  - manifest.json を取得
  - manifest に記載された JS を動的に読み込む

- **manifest.json**

  - assets 配下にあるハッシュ化 JS の一覧
  - ビルド時に自動生成

- **ハッシュ化 JS（assets/\*.js）**
  - 中身が変わるたびにファイル名が変わる
  - 長期キャッシュ前提

---

## 3. JS 読み込み方式

### loader.js の役割

loader.js は、以下の処理のみを担当する。

```js
(async () => {
  const res = await fetch("/assets/manifest.json", { cache: "no-store" });
  const { files } = await res.json();

  for (const file of files) {
    const s = document.createElement("script");
    s.src = `/assets/${file}`;
    document.head.appendChild(s);
  }
})();
```

- JS ファイル名は一切直書きしない
- ファイル名が都度変わっても loader.js は変更不要
- 読み込む対象は manifest.json が決定する

---

## 4. ビルド（PowerShell）側の責務

PowerShell スクリプトでは以下を行う。

1. js/ 配下の元 JS をハッシュ化して assets/ にコピー
2. assets/ をスキャンして manifest.json を自動生成
3. 旧ハッシュ JS を削除

---

## 5. キャッシュ設計のベストプラクティス

| 対象                  | キャッシュ方針              | 理由                                        |
| --------------------- | --------------------------- | ------------------------------------------- |
| /assets/\*.js         | max-age=31536000, immutable | ハッシュで内容が保証されるため              |
| /assets/manifest.json | no-store                    | 常に最新 JS 一覧を取得したいため            |
| /loader.js            | no-cache                    | manifest 取得ロジックの更新を反映させるため |
| /index.html           | no-cache                    | 入口が古いままになる事故を防ぐため          |

---

## 6. まとめ

本構成では「キャッシュさせるもの」と「させないもの」を明確に分離することで、  
HTML を固定したまま安全に JavaScript を更新できる構成を実現した。

## コマンド

hogehoge.ps1 のあるディレクトリで

```
powershell -ExecutionPolicy Bypass -File .\hogehoge.ps1
```
