class PokernowImportsController < ApplicationController
  before_action :set_game

  inertia_share flash: -> { flash.to_hash }

  # GET /clubs/1/games/1/pokernow_import/new
  def new
    render inertia: "PokernowImport/New", props: {
      club: @club.as_json(only: %i[id currency]),
      game: @game.as_json(only: %i[id date]),
      players: @club.players.order(:name).as_json(only: %i[id name])
    }
  end

  # POST /clubs/1/games/1/pokernow_import
  def create
    import = PokerNow::Import.new(
      game: @game,
      # Values are checked by the import: "new", "skip" or one of this club's players.
      mapping: params[:mapping].respond_to?(:to_unsafe_h) ? params[:mapping].to_unsafe_h : {},
      ledger: upload_text(:ledger),
      log: upload_text(:log),
      chips_per_unit: params[:chips_per_unit]
    )

    if import.save
      redirect_to club_game_path(@club, @game), notice: "Imported from PokerNow."
    else
      redirect_to new_club_game_pokernow_import_path(@club, @game), inertia: { errors: { base: import.errors.join("\n") } }
    end
  end

  private
    def set_game
      @club = Club.find(params[:club_id])
      @game = @club.games.find(params[:game_id])
    end

    def upload_text(key)
      file = params[key]
      return unless file.respond_to?(:read)

      file.read.force_encoding(Encoding::UTF_8).scrub
    end
end
