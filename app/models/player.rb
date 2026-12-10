# Stores player profiles, players have a username and password.
class Player < ApplicationRecord

  has_secure_password
  
  has_many :north_games, class_name: "GameRecord", foreign_key: :north_player_id, dependent: :nullify
  has_many :south_games, class_name: "GameRecord", foreign_key: :south_player_id, dependent: :nullify

  def fetchGames
    GameRecord.where("north_player_id = :id OR south_player_id = :id", id: id)
  end
end
