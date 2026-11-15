class AddForeignKeyToSuiteTestCases < ActiveRecord::Migration[6.1]
  def change
    add_foreign_key :suite_test_cases, :suites, on_delete: :cascade
  end
end
