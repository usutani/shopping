require "test_helper"

class BackupJobTest < ActiveJob::TestCase
  # VACUUM INTO はトランザクションの中では実行できない
  self.use_transactional_tests = false

  setup { @directory = Pathname(Dir.mktmpdir) }
  teardown { FileUtils.rm_rf @directory }

  test "writes a copy of the database" do
    BackupJob.perform_now(directory: @directory)

    backup = @directory.join("#{Date.current.iso8601}.sqlite3")
    assert backup.exist?

    db = SQLite3::Database.new(backup.to_s)
    assert_equal Item.count, db.get_first_value("SELECT COUNT(*) FROM items")
  ensure
    db&.close
  end

  test "keeps 30 days of backups including today" do
    old = @directory.join("#{(Date.current - 30).iso8601}.sqlite3").tap { FileUtils.touch _1 }
    recent = @directory.join("#{(Date.current - 29).iso8601}.sqlite3").tap { FileUtils.touch _1 }

    BackupJob.perform_now(directory: @directory)

    assert_not old.exist?
    assert recent.exist?
  end

  test "keeps backups made before updates by genkan" do
    update_backup = @directory.join("production-20200101-120000.sqlite3").tap { FileUtils.touch _1 }

    BackupJob.perform_now(directory: @directory)

    assert update_backup.exist?
  end

  test "writes next to the database by default" do
    database = Pathname(ApplicationRecord.connection_db_config.database).expand_path(Rails.root)
    backup = database.dirname.join("backups", "#{Date.current.iso8601}.sqlite3")

    BackupJob.perform_now

    assert backup.exist?
  ensure
    FileUtils.rm_f backup
  end
end
