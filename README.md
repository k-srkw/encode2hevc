# encode2hevc

Apple Silicon（M1/M2/M3など）向けのVideoToolboxハードウェアエンコーダーを使用して、動画ファイルをH.265(HEVC)形式にエンコードするBashスクリプトです。

## 特徴

- **ハードウェアアクセラレーション**: VideoToolboxを使用した高速エンコード
- **バッチ処理**: 複数の動画ファイルを一度に処理可能
- **高品質**: 10bit H.265 Main10プロファイル、BT.709カラースペース対応
- **メタデータ保持**: 撮影時刻、位置情報などのメタデータを自動的に引き継ぎ
- **柔軟な設定**: 環境変数による詳細なエンコードパラメータ制御
- **安全な処理**: 既存ファイルの上書き保護、部分ファイルの使用

## 要件

- **macOS**: Apple Silicon（M1/M2/M3など）またはIntel Mac（特定のGPUが必要）
- **FFmpeg**: システムにFFmpegがインストールされている必要があります

### FFmpegのインストール

```bash
brew install ffmpeg
```

## インストール

1. リポジトリをクローンまたはダウンロード
2. スクリプトに実行権限を付与:

```bash
chmod +x encode_hevc_vt.sh
```

## 使用方法

### 基本的な使用

```bash
# カレントディレクトリのすべてのMP4ファイルをエンコード
./encode_hevc_vt.sh *.MP4

# 特定のファイルをエンコード
./encode_hevc_vt.sh video1.MP4 video2.MOV

# 出力ディレクトリを指定
./encode_hevc_vt.sh -o ~/Downloads/encoded/ *.MP4
```

### コマンドラインオプション

- `-o, --out-dir`: 出力先ディレクトリを指定（未指定の場合は入力ファイルと同じディレクトリ）
- `-h, --help`: ヘルプメッセージを表示
- `--`: 以降の引数をすべて入力ファイルとして扱う

### 環境変数による設定

エンコードパラメータは環境変数で制御できます：

```bash
# ビットレートを25Mに設定してエンコード
BITRATE=25M ./encode_hevc_vt.sh video.MP4

# 音声ビットレートを256kに設定
AUDIO_BR=256k ./encode_hevc_vt.sh video.MP4

# 既存ファイルを上書き
OVERWRITE=1 ./encode_hevc_vt.sh video.MP4

# 複数の設定を組み合わせ
BITRATE=25M AUDIO_BR=256k ./encode_hevc_vt.sh -o out/ *.MP4
```

#### 利用可能な環境変数

| 変数名 | 既定値 | 説明 |
|--------|--------|------|
| `BITRATE` | `18M` | 映像ビットレート（例: `18M`, `25M`） |
| `MAXRATE` | 自動算出 | 最大ビットレート（未指定時はBITRATEの約1.33倍） |
| `BUFSIZE` | 自動算出 | バッファサイズ（未指定時はBITRATEの2倍） |
| `AUDIO_BR` | `192k` | 音声ビットレート（例: `192k`, `256k`） |
| `OVERWRITE` | `0` | `1`に設定すると既存出力を上書き |
| `SUFFIX` | `h265_vt_${BITRATE}` | 出力ファイル名の末尾サフィックス |

## 出力ファイル

### 命名規則

出力ファイル名は以下の形式になります：

```
${入力ファイル名（拡張子除く）}_${SUFFIX}.mp4
```

**例:**
- `video.MP4` → `video_h265_vt_18M.mp4`
- `clip.MOV` → `clip_h265_vt_18M.mp4`

### エンコード設定

- **コーデック**: H.265/HEVC (Main10プロファイル)
- **ピクセルフォーマット**: 10bit (yuv420p10le)
- **カラースペース**: BT.709
- **音声**: AAC
- **コンテナ**: MP4（ストリーミング最適化済み）

## 使用例

### 例1: 基本的なエンコード

```bash
./encode_hevc_vt.sh my_video.MP4
```

出力: `my_video_h265_vt_18M.mp4`

### 例2: 高品質エンコード

```bash
BITRATE=25M AUDIO_BR=256k ./encode_hevc_vt.sh -o encoded/ video.MP4
```

### 例3: バッチ処理

```bash
./encode_hevc_vt.sh -o ~/Videos/encoded/ /path/to/videos/*.MP4
```

### 例4: 既存ファイルを上書き

```bash
OVERWRITE=1 ./encode_hevc_vt.sh video.MP4
```

## トラブルシューティング

### FFmpegが見つからない

```
ffmpeg が見つかりません (brew install ffmpeg 等)
```

**解決方法**: FFmpegをインストールしてください。

```bash
brew install ffmpeg
```

### VideoToolboxが利用できない

Intel Macの場合、特定のGPUが必要です。Apple Silicon Macでは通常問題ありません。

### エンコードが失敗する

- 入力ファイルが存在するか確認してください
- 十分なディスク容量があるか確認してください
- FFmpegのバージョンが最新か確認してください

## 注意事項

1. **Apple Silicon推奨**: VideoToolboxはApple Siliconで最も効率的に動作します
2. **メタデータ保持**: 撮影時刻、位置情報などのメタデータは自動的に保持されます
3. **既存ファイル保護**: 既定では既存の出力ファイルは上書きされません（`OVERWRITE=1`で変更可能）
4. **部分ファイル**: エンコード中は`.partial`拡張子の一時ファイルが作成され、完了後にリネームされます

## 関連リンク

- [FFmpeg VideoToolbox](https://ffmpeg.org/ffmpeg-codecs.html#hevc_005fvideotoolbox)
- [H.265/HEVC](https://en.wikipedia.org/wiki/High_Efficiency_Video_Coding)
- [BT.709](https://en.wikipedia.org/wiki/Rec._709)

