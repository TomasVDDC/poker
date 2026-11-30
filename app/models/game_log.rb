# The PokerNow hand history a game was imported from.
class GameLog < ApplicationRecord
  belongs_to :game
  validates :content, presence: true
  validates :chips_per_unit, numericality: { greater_than: 0 }
end
