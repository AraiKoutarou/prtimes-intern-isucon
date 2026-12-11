# private-isu チューニング記録

PR TIMES 学生インターン課題として [catatsuy/private-isu](https://github.com/catatsuy/private-isu) のPHP実装をチューニングした記録です。

## 実行環境

- マシン: Apple M1 / メモリ 16GB
- 起動方法: Docker Compose（Docker 28.4.0）
  - app（php:8.3-fpm）/ nginx 1.30 / MySQL 9.7 / memcached 1.6
  - app・mysql はそれぞれ CPU 1コア、メモリ 1GB に制限（`compose.yml` の初期設定のまま。最後まで変えていない）
- ベンチマーカーもアプリと同じ Mac の上で動かしている
- ベンチマーク実行コマンド:

```sh
docker run --rm --network host -i private-isu-benchmarker /bin/benchmarker -t http://host.docker.internal -u /opt/userdata
```

## スコア

| 状態 | score | success | fail | 計測日 |
| --- | ---: | ---: | ---: | --- |
| 初期状態（PHP実装） | 1058 | 1074 | 5 | 2026-12-11 |
| 最終（4回の平均） | 145339 | 138166 | 0〜1 | 2026-12-11 |

### 初期状態のベンチマーク出力

```json
{"pass":true,"score":1058,"success":1074,"fail":5,"messages":["リクエストがタイムアウトしました (GET /)","リクエストがタイムアウトしました (GET /logout)","リクエストがタイムアウトしました (POST /login)"]}
```

### 最終状態のベンチマーク出力

#11 を merge した後の `main` で4回計測した。

```json
{"pass":true,"score":151337,"success":142735,"fail":0,"messages":[]}
{"pass":true,"score":151673,"success":143143,"fail":0,"messages":[]}
{"pass":true,"score":126688,"success":123825,"fail":1,"messages":["リクエストがタイムアウトしました (POST /register)"]}
{"pass":true,"score":151657,"success":142962,"fail":0,"messages":[]}
```

同じコードでも計測のたびにスコアが振れる（この4回では約127,000〜152,000）。ベンチマーカーがアプリと同じ Mac の上で動いていて、CPU を取り合っているためと考えている。

## 変更の一覧

| PR | 内容 | 種類 | スコア（平均） |
| --- | --- | --- | ---: |
| - | 初期状態 | - | 1058 |
| [#1](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/1) | 現在のDBスキーマを `db/schema.sql` に保存 | 準備 | 変化なし |
| [#2](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/2) | `comments` と `posts` にインデックスを追加 | スキーマ | 約16,800 |
| [#3](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/3) | N+1クエリを解消し、投稿一覧の取得に `LIMIT` を付ける | コード | 約19,600 |
| [#4](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/4) | 画像をファイルに書き出し、nginx から直接配信する | コード | 約33,500 |
| [#5](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/5) | パスワードのハッシュ計算を `openssl` コマンドから `hash()` に置き換える | コード | 約34,000（変化なし） |
| [#6](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/6) | 投稿一覧のクエリで `STRAIGHT_JOIN` を使う | コード | 約40,100 |
| [#7](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/7) | PDO の持続的接続を使う | コード | 約40,400（変化なし） |
| [#8](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/8) | nginx で画像と静的ファイルに `Cache-Control` を付ける | ミドルウェア | 約134,000 |
| [#9](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/9) | 画像ファイルの置き換えと重なったときに 404 を返す不具合を直す | コード・ミドルウェア | 変化なし（fail をなくす修正） |
| [#10](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/10) | Composer のクラス読み込みを最適化する | ビルド手順 | 変化なし |
| [#11](https://github.com/AraiKoutarou/prtimes-intern-isucon/pull/11) | opcache で PHP ファイルの更新確認をやめる | ミドルウェア | 変化なし |

各 PR の説明に、変更した理由、変更前後のスコア、スコアが変わらなかった場合の考察を書いている。

## 総括

初期スコア 1058 から、最終的に平均 145,339 まで上がった。

### 進め方

「ボトルネックを測る → 一番重いところを直す → スコアを測る」を繰り返した。

- 何が遅いかは、推測ではなく計測で確かめるようにした
  - MySQL のスロークエリログを集計して、重いクエリを特定した
  - ベンチマーク中に `docker stats` でコンテナごとの CPU 使用率を見て、どこが詰まっているかを確認した
  - nginx のアクセスログで、どのリクエストが多いかを数えた
- 変更のたびに、主要な5ページの HTML を変更前と比べて、表示内容が変わっていないことを確かめた

### 効いた変更

- **インデックスの追加（#2）**：`comments` テーブル（約10万件）に `post_id` のインデックスがなく、トップページ1回の表示で全件スキャンが約40回起きていた。インデックスを足しただけで、タイムアウトが続出してスコア0になっていた状態から約16,800まで上がった
- **画像を nginx から配信（#4）**：画像1枚ごとに PHP と MySQL を通っていたのをやめ、ファイルにして nginx から直接返すようにした
- **`STRAIGHT_JOIN`（#6）**：スロークエリログを集計したところ、#3 で書いた投稿一覧のクエリが MySQL の時間の8割を占めていた。MySQL が JOIN の順番を誤って約1万行を読んでいたので、順番を固定して20行で済むようにした。自分で入れた変更が新しいボトルネックになることがあると分かった
- **`Cache-Control`（#8）**：ベンチマーカーのソースを読み、`Cache-Control` があれば2回目以降は `304 Not Modified` で済むことを確認して入れた。画像のリクエストの96%が本体を送らずに済むようになり、スコアが約3.3倍になった

### 効かなかった変更

#5、#7、#10、#11 はスコアに表れなかった。

- #5 の時点ではボトルネックが MySQL だったため、PHP 側を軽くしてもスコアは変わらなかった
- #7、#10、#11 は、PHP の処理のうちごく一部を減らすもので、計測のばらつき（約±7〜10%）に埋もれた
- PHP-FPM のワーカー数（5、10、20）も試したが、スコアが変わらなかったので PR にはしなかった

どれも、ボトルネックではない場所を直しても全体は速くならない、という例だと考えている。

### 見つけた不具合

#4 で入れた画像のファイル書き出しに、同じファイルを2回書き込むと nginx がまれに 404 を返す不具合があった（約13万リクエストに1回）。ファイルの置き換えを続けながらリクエストを送るテストで再現させ、#9 で直した。

### やらなかったこと

- **CPU・メモリの上限の変更**：`compose.yml` の上限を上げればスコアは伸びるはずだが、問題の前提となる環境を変えることになるのでやらなかった
- **フロントエンド（CSS・JS・HTML）の変更**：ベンチマーカーはブラウザとして画面を描画しないので、表示を速くしてもスコアには関係しない。また、静的ファイルは MD5 ハッシュで、HTML は要素の構造でチェックされているため、変えると失敗になる
- **ページ全体のキャッシュ**：トップページなどの結果を memcached にキャッシュする方法は効果が大きい可能性がある。ただ、投稿やコメントのたびにキャッシュを正しく消す必要があり、古い内容を返す不具合を生みやすいので見送った

### 今後やるとしたら

最後の時点では、PHP（app コンテナ）の CPU が上限の1コアに張り付いている。これ以上伸ばすには、PHP に届くリクエストそのものを減らす必要がある。次は次の2つを試したい。

- ページ全体のキャッシュ
- ログイン中のユーザー情報をセッションに持たせて、毎リクエストの DB 問い合わせをなくす
