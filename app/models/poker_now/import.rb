module PokerNow
  # Fills a game's player sessions from PokerNow exports: money in and out from
  # the ledger, playing stats from the full log. Either file is optional.
  #
  # `mapping` says which club player each PokerNow player is:
  #   { "pokernow player id" => "<player id>" | "new" | "skip" }
  # Several PokerNow ids may map to one player (someone who rejoined from another
  # device); their chips and counts are added together.
  class Import
    attr_reader :errors

    def initialize(game:, mapping:, ledger: nil, log: nil, chips_per_unit: 1)
      @game = game
      @club = game.club
      @mapping = mapping.to_h.transform_keys(&:to_s).transform_values(&:to_s)
      @ledger_text = ledger.presence
      @log_text = log.presence
      @chips_per_unit = BigDecimal(chips_per_unit.to_s.presence || "1")
      @errors = []
    rescue ArgumentError
      @errors = [ "Chips per #{game.club.currency} must be a number" ]
    end

    # => true, or false with #errors filled in and nothing saved.
    def save
      return false if errors.any?
      return invalid("Chips per #{@club.currency} must be greater than 0") unless @chips_per_unit.positive?
      return invalid("Upload the ledger, the full log, or both") unless @ledger_text || @log_text

      ledger = @ledger_text ? Ledger.parse(@ledger_text) : {}
      stats = @log_text ? HandStats.compute(HandStats.messages(@log_text)) : {}
      names = stats.transform_values { |s| s["name"] }.merge(ledger.transform_values { |l| l[:name] })

      ActiveRecord::Base.transaction do
        players_by_id(names).group_by { |_, player| player }.each do |player, pairs|
          ids = pairs.map(&:first)
          apply(player, ledger.values_at(*ids).compact, stats.values_at(*ids).compact)
        end
        raise ActiveRecord::Rollback if errors.any?

        if @log_text
          log = GameLog.find_or_initialize_by(game: @game)
          log.update!(content: @log_text, chips_per_unit: @chips_per_unit)
        end
      end

      errors.empty?
    rescue InvalidFile => e
      invalid(e.message)
    end

    private
      def invalid(message)
        errors << message
        false
      end

      # [[pokernow id, Player]] for every PokerNow player not skipped.
      def players_by_id(names)
        names.filter_map do |id, name|
          choice = @mapping[id]
          next if choice.blank? || choice == "skip"

          player = choice == "new" ? find_or_create_player(name) : @club.players.find_by(id: choice)
          if player
            [ id, player ]
          else
            errors << "#{name} is mapped to a player who isn't in this club"
            nil
          end
        end
      end

      def find_or_create_player(name)
        @club.players.where("lower(name) = ?", name.downcase).first || @club.players.create!(name: name)
      end

      def apply(player, ledger_rows, stat_rows)
        session = @game.player_sessions.find_or_initialize_by(player: player)

        if ledger_rows.any?
          buy_in = ledger_rows.sum { |r| r[:buy_in] }
          net = ledger_rows.sum { |r| r[:net] }
          session.amount_in = to_money(buy_in)
          session.amount_out = to_money(buy_in + net)
        end

        if stat_rows.any?
          counts = HandStats.combine(stat_rows)
          session.hand_stats = counts.merge("biggest_pot" => to_money(counts["biggest_pot"]).to_f)
        end

        if session.new_record? && ledger_rows.empty?
          return errors << "#{player.name} has no session in this game yet. Upload the ledger too, or add their session first."
        end

        session.save || errors.concat(session.errors.full_messages.map { |m| "#{player.name}: #{m}" })
      end

      def to_money(chips)
        (BigDecimal(chips.to_s) / @chips_per_unit).round(2)
      end
  end
end
