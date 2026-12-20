class AllowNullActivityOnCrossTrainingSessions < ActiveRecord::Migration[8.1]
  def change
    change_column_null :cross_training_sessions, :activity, true
  end
end
