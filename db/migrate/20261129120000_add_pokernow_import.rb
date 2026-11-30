class AddPokernowImport < ActiveRecord::Migration[8.0]
  def change
    # Per player counts from the game's PokerNow hand history (see PokerNow::HandStats).
    # Null for sessions entered by hand.
    add_column :player_sessions, :hand_stats, :json

    # The uploaded hand history, kept so stats added later can be backfilled.
    create_table :game_logs do |t|
      t.references :game, null: false, foreign_key: true, index: { unique: true }
      t.text :content, null: false
      # PokerNow counts chips; this converts them into the club's currency.
      t.decimal :chips_per_unit, precision: 10, scale: 2, null: false, default: 1
      t.timestamps
    end
  end
end
