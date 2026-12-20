# 本番のデータベースを毎日1回、完全なコピーとして書き出す。
# 動作中の SQLite（WAL モード）を安全にコピーするため VACUUM INTO を使う。
class BackupJob < ApplicationJob
  KEEP = 30.days

  def perform(directory: Rails.root.join("storage/backups"))
    directory = Pathname(directory)
    FileUtils.mkdir_p directory

    backup directory.join("#{Date.current.iso8601}.sqlite3")
    prune directory
  end

  private
    def backup(path)
      tmp = path.sub_ext(".sqlite3.tmp")
      FileUtils.rm_f tmp

      ApplicationRecord.connection.execute "VACUUM INTO #{ApplicationRecord.connection.quote(tmp.to_s)}"
      File.rename tmp, path
    end

    def prune(directory)
      cutoff = (Date.current - KEEP).iso8601

      directory.glob("*.sqlite3").each do |file|
        file.delete if file.basename(".sqlite3").to_s < cutoff
      end
    end
end
