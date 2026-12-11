-- 段階1: 検索・並べ替えに使われる列にインデックスを追加する

-- 投稿ごとのコメント数とコメント一覧（make_posts）
--   SELECT COUNT(*) FROM comments WHERE post_id = ?
--   SELECT * FROM comments WHERE post_id = ? ORDER BY created_at DESC LIMIT 3
ALTER TABLE `comments` ADD INDEX `post_id_created_at_idx` (`post_id`, `created_at`);

-- ユーザーページのコメント数
--   SELECT COUNT(*) FROM comments WHERE user_id = ?
ALTER TABLE `comments` ADD INDEX `user_id_idx` (`user_id`);

-- トップページと /posts の新着順一覧
--   SELECT ... FROM posts ORDER BY created_at DESC
--   SELECT ... FROM posts WHERE created_at <= ? ORDER BY created_at DESC
ALTER TABLE `posts` ADD INDEX `created_at_idx` (`created_at`);

-- ユーザーページの投稿一覧
--   SELECT ... FROM posts WHERE user_id = ? ORDER BY created_at DESC
ALTER TABLE `posts` ADD INDEX `user_id_created_at_idx` (`user_id`, `created_at`);
