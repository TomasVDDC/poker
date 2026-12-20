
class PlayersController < ApplicationController
  allow_unauthenticated_access only: %i[ shared ]

  before_action :set_player, only: %i[ show edit update destroy ]
  before_action :set_club, only: %i[ new show edit create update destroy]

  inertia_share flash: -> { flash.to_hash }

  # GET /players
  def index
    @players = Player.all
    render inertia: "Player/Index", props: {
      players: @players.map do |player|
        serialize_player(player)
      end
    }
  end

  # GET /players/1
  def show
    render inertia: "Player/Show", props: {
      chart_data: create_chart(@player),
      stats: create_stats(@player),
      hand_stats: create_hand_stats(@player),
      player: serialize_player(@player),
      club: serialize_club(@club)
    }
  end

  def shared
    @club = Club.find_by!(share_token: params[:share_token])
    @player = @club.players.find(params[:id])
    render inertia: "Player/Show", props: {
      chart_data: create_chart(@player),
      stats: create_stats(@player),
      hand_stats: create_hand_stats(@player),
      player: serialize_player(@player),
      club: serialize_club(@club),
      read_only: true,
      share_token: params[:share_token]
    }
  end

  # GET /players/new
  def new
    logger.info "Params new #{params}"
    @players = @club.players
    @player = Player.new
    render inertia: "Player/New", props: {
      club: serialize_club(@club),
      game: serialize_game(@game),
      player: serialize_player(@player),
      players: @players.map do |player|
        serialize_player(player)
      end,
      redirect_to: params[:redirect_to]
    }
  end

  # GET /players/1/edit
  def edit
    render inertia: "Player/Edit", props: {
      player: serialize_player(@player),
      club: serialize_club(@club)
    }
  end

  # POST /players
  def create
    logger.info "Params create #{params}"
    @player = @club.players.build(player_params)

    if @player.save
      # redirect_to params[:redirect_to], notice: "Player was successfully created."
      redirect_to new_club_player_path(@club, redirect_to: params[:redirect_to]), notice: "Player was successfully created."
    else
      redirect_to new_club_player_path(@club, redirect_to: params[:redirect_to]), inertia: { errors: @player.errors }
    end
  end

  # PATCH/PUT /players/1
  def update
    if @player.update(player_params)
      redirect_to club_path(@club), notice: "Player was successfully updated."
    else
      redirect_to edit_player_url(@player), inertia: { errors: @player.errors }
    end
  end

  # DELETE /players/1
  def destroy
    @player.destroy!
    redirect_to club_path(@club), notice: "Player was successfully destroyed."
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_player
      @player = Player.find(params[:id])
    end

    def set_club
      @club = Club.find(params[:club_id])
    end

    # Only allow a list of trusted parameters through.
    def player_params
      params.require(:player).permit(:name)
    end

    def serialize_player(player)
      player.as_json(only: [
        :id, :club_id, :name
      ])
    end

    def serialize_club(club)
      club.as_json(only: [
        :id, :currency
      ])
    end

    def serialize_game(game)
      game.as_json(only: [
        :id
      ])
    end

    # One point per club game from the player's first game on, including games
    # they sat out (their winnings carry over, but others can pass them on the
    # leaderboard then). Each point has the player's cumulative winnings under
    # their name and their leaderboard position under "__rank": ranked by total
    # winnings among the players who had played by that game, players level on
    # winnings sharing a position.
    def create_chart(player)
      chart_data = []
      totals = {}

      player.club.games.includes(:player_sessions).order(:id).each do |game|
        game.player_sessions.each do |player_session|
          totals[player_session.player_id] = totals.fetch(player_session.player_id, 0) + player_session.net_profit
        end
        next unless totals.key?(player.id)

        own = totals[player.id]
        chart_data << {
          "date" => game.date,
          player.name => own.to_f,
          "__rank" => 1 + totals.values.count { |total| total > own },
          "__players" => totals.size
        }
      end
      chart_data
    end

    def create_stats(player)
      stats = {}
      stats["number_of_games"] = player.player_sessions.length
      biggest_win = player.player_sessions.map(&:net_profit).max
      biggest_loss = player.player_sessions.map(&:net_profit).min
      stats["biggest_win"] = number_to_currency(biggest_win, :unit => player.club.currency)
      stats["biggest_loss"] = number_to_currency(biggest_loss, :unit => player.club.currency)
      return stats
    end

    # Lifetime playing stats over the games imported from PokerNow, or nil if none were.
    def create_hand_stats(player)
      sessions = player.player_sessions.select(&:hand_stats)
      counts = PokerNow::HandStats.combine(sessions.map(&:hand_stats))
      return unless counts

      PokerNow::HandStats.summary(counts).merge(
        games: sessions.size,
        biggest_pot: number_to_currency(counts["biggest_pot"], unit: player.club.currency)
      )
    end




end
