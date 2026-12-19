class CreateDocuments < ActiveRecord::Migration[7.2]
  def change
    create_table :documents do |t|
      t.string :title, null: false
      t.text :description
      t.string :category, null: false, default: "other"
      t.references :building, null: true, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.datetime :published_at
      t.string :external_url

      t.timestamps
    end

    add_index :documents, :category
    add_index :documents, :published_at
  end
end
