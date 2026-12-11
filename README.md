# private-isu チューニング記録

PR TIMES 学生インターン課題として [catatsuy/private-isu](https://github.com/catatsuy/private-isu) のPHP実装をチューニングした記録です。

## 実行環境

- マシン: Apple M1 / メモリ 16GB
- 起動方法: Docker Compose（Docker 28.4.0）
  - app（php:8.3-fpm）/ nginx 1.30 / MySQL 9.7 / memcached 1.6
  - app・mysql はそれぞれ CPU 1コア、メモリ 1GB に制限（`compose.yml` の初期設定のまま）
- ベンチマーク実行コマンド:

```sh
docker run --rm --network host -i private-isu-benchmarker /bin/benchmarker -t http://host.docker.internal -u /opt/userdata
```

## スコア

| 状態 | score | success | fail | 計測日 |
| --- | ---: | ---: | ---: | --- |
| 初期状態（PHP実装） | 1058 | 1074 | 5 | 2026-12-11 |
| 最終 | - | - | - | - |

### 初期状態のベンチマーク出力

```json
{"pass":true,"score":1058,"success":1074,"fail":5,"messages":["リクエストがタイムアウトしました (GET /)","リクエストがタイムアウトしました (GET /logout)","リクエストがタイムアウトしました (POST /login)"]}
```

## 総括

（チューニング完了後に記入）
