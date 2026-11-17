class CreatePasskeys < ActiveRecord::Migration[8.1]
  def change
    # 資料 9枚目 ③: ユーザーごとのランダムな WebAuthn user handle
    add_column :users, :webauthn_id, :string
    add_index :users, :webauthn_id, unique: true

    create_table :passkeys do |t|
      t.references :user, null: false, foreign_key: true
      t.string :credential_id, null: false, index: { unique: true }
      t.text :public_key, null: false
      t.integer :sign_count, null: false, default: 0
      t.string :name, null: false
      t.datetime :last_used_at
      t.timestamps
    end
  end
end
