## セットアップの実施について
ActiveStorageの導入が必要なため、以下のコマンドで導入してマイグレーションを行う

```
rails active_storage:install
rails db:migrate
```

## `libvips`の導入について
報告一覧のサムネイル生成に`libvips`を使用するため、ローカル環境に導入しておく
未導入の場合はサムネイル画像が表示されなくなってしまう

```
sudo apt install libvips
```

macOSの場合は `brew install vips` で導入する
