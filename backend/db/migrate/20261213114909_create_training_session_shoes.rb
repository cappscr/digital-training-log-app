class CreateTrainingSessionShoes < ActiveRecord::Migration[8.1]
  def change
    create_table :training_session_shoes, id: :string do |t|
      t.belongs_to :training_session, null: false, foreign_key: true, type: :string
      t.belongs_to :running_shoe, null: false, foreign_key: true, type: :string
      t.decimal :distance, precision: 5, scale: 2
      t.string :distance_unit
      t.integer :position, null: false

      t.timestamps

      t.index [ :training_session_id, :running_shoe_id ], unique: true
      t.index [ :training_session_id, :position ], unique: true
    end
  end
end
