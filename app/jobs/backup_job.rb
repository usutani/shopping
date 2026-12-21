# 本番のデータベースを毎日1回、完全なコピーとして書き出す。
# 動作中の SQLite（WAL モード）を安全にコピーするため VACUUM INTO を使う。
# 保存先はデータベースと同じフォルダの backups/（DATABASE_PATH を変えれば一緒に移る）。
class BackupJob < ApplicationJob
  KEEP = 30.days
  NAME = /\A\d{4}-\d{2}-\d{2}\.sqlite3\z/

  def perform(directory: default_directory)
    directory = Pathname(directory)
    FileUtils.mkdir_p directory

    backup directory.join("#{Date.current.iso8601}.sqlite3")
    prune directory
  end

  private
    def default_directory
      Pathname(ApplicationRecord.connection_db_config.database).expand_path(Rails.root).dirname.join("backups")
    end

    def backup(path)
      tmp = path.sub_ext(".sqlite3.tmp")
      FileUtils.rm_f tmp

      ApplicationRecord.connection.execute "VACUUM INTO #{ApplicationRecord.connection.quote(tmp.to_s)}"
      File.rename tmp, path
    end

    # 当日分を含めて KEEP の日数分を残し、それより古いものを消す。
    # 日付の名前のファイル（このジョブが作ったもの）だけを消す。
    # bin/update-live が作る production-*.sqlite3 には触れない。
    def prune(directory)
      cutoff = (Date.current - KEEP).iso8601

      directory.children.each do |file|
        name = file.basename.to_s
        file.delete if name.match?(NAME) && name.delete_suffix(".sqlite3") <= cutoff
      end
    end
end
