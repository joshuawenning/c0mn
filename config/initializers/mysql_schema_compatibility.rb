# SQLite dumps foreign-key columns as integer, while MySQL primary keys are
# bigint. schema.rb loaded that way fails add_foreign_key after earlier tables
# have already been created. The next db:prepare then cannot drop those tables
# because MySQL ignores DROP TABLE ... CASCADE. Keep dumps portable, and ignore
# foreign keys while loading a schema so a partial load can be retried.

ActiveRecord::Schema::Definition.prepend(Module.new do
  def define(info, &block)
    connection_pool.with_connection do |connection|
      connection.disable_referential_integrity do
        super
      end
    end
  end
end)

ActiveSupport.on_load(:active_record_sqlite3adapter) do
  ActiveRecord::ConnectionAdapters::SQLite3::SchemaDumper.prepend(Module.new do
    private

    def schema_type(column)
      integer_foreign_key?(column) ? :bigint : super
    end

    def integer_foreign_key?(column)
      return false unless column.type == :integer && table_name

      @connection.foreign_keys(table_name).any? do |foreign_key|
        Array(foreign_key.column).include?(column.name)
      end
    end
  end)
end
