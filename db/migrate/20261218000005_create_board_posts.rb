class CreateBoardPosts < ActiveRecord::Migration[7.2]
  def change
    create_table :board_posts do |t|
      t.references :building, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :body, null: false
      t.string :category, null: false, default: "discussion"
      t.boolean :pinned, null: false, default: false
      t.integer :board_comments_count, null: false, default: 0

      t.timestamps
    end

    add_index :board_posts, :category
    add_index :board_posts, :pinned

    create_table :board_comments do |t|
      t.references :board_post, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false

      t.timestamps
    end
  end
end
