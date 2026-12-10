class RenamePassword < ActiveRecord::Migration[7.2]
  def change
        rename_column :players, :password, :password_digest
  end
end