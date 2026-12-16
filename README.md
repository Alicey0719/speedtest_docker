# speedtest_docker

https://speedtest.alicey.dev/ のイメージ。[LibreSpeed speedtest-go](https://github.com/librespeed/speedtest-go) をソースからビルドし、`assets/` のフロント (LibreSpeed v5.2.4 ベース、もとは alicey.dev/speedtest/) を同梱する。

- image: `ghcr.io/alicey0719/speedtest_docker:<YYYY-MM-DD_HH-MM>` (`latest` もあり)
- main に push すると `docker-build-prod-ci` が build して push する。PR では build だけを行う。
- deploy は mond-k8s-manifests の `alicey-speedtest/server.yaml` のタグを更新する。

## イメージ
- speedtest-go はリリースタグを固定し、そのタグが想定どおりのコミットかを確認してからビルドする (`Dockerfile` の `SPEEDTEST_GO_VERSION` / `SPEEDTEST_GO_COMMIT`)。
  - upstream のイメージは `:master` タグしかない。リリースバイナリも古い Go でビルドされている。
  - Go の標準ライブラリの修正は、golang ベースイメージの更新で取り込む。
  - golang イメージは Docker Hub ではなく、Docker 公式イメージのミラー `public.ecr.aws/docker/library/golang` から取る (digest は Docker Hub と同じ)。GitHub の runner から Docker Hub へ認証なしで pull すると 429 になるため。
- Renovate はベースイメージ、speedtest-go のタグとコミットを 7 日経ってから更新する。
- 実行イメージは `scratch`、UID 12345。
  - `database_type="none"` なら実行中に何も書かないので、read-only rootfs で動く。
  - `settings.toml` はイメージに含めない。`/app/settings.toml` にマウントする。
- client IP について: v1.1.6 は X-Forwarded-For の先頭を使う。それより新しい upstream では `trusted_proxies` の設定が必要になる。

## ローカルで動かす
```sh
docker compose up --build   # http://localhost:8989/
```
`compose.yaml` は `settings.example.toml` をマウントする。

## ライセンス
`assets/` (LibreSpeed) と、ビルドする speedtest-go はどちらも GNU LGPL v3 (`LICENSES/LGPL-3.0.txt`)。
