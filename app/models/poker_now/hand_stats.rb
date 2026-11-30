require "csv"

module PokerNow
  # Per player counts from a PokerNow hand history (Log / Ledger -> Full log ->
  # Download). Counts rather than percentages, so several games add up: VPIP over
  # a player's games is the summed vpip over the summed hands.
  module HandStats
    COUNTERS = %w[
      hands vpip pfr three_bet_chances three_bets preflop_folds
      faced_bets folds_to_bet aggressive_actions passive_actions hands_won
    ].freeze

    PLAYER = /\A"(.+) @ ([^"\s]+)" (.+)\z/
    SEATED = /#\d+ "(.+?) @ ([^"\s]+)" \(/
    ACTION = /\A(folds|checks|calls|bets|raises)\b/
    COLLECTED = /\Acollected ([\d.,]+)/

    # The log's messages, oldest first. PokerNow writes the newest entry first
    # and numbers every entry in `order`.
    def self.messages(text)
      rows = CSV.parse(text.to_s.delete_prefix("﻿"), headers: true)
      entry = (%w[entry msg] & rows.headers).first
      raise InvalidFile, "The log file has no entry column" unless entry

      order = (%w[order createdAt] & rows.headers).first
      return rows.map { |row| row[entry].to_s }.reverse unless order

      rows.sort_by { |row| row[order].to_i }.map { |row| row[entry].to_s }
    rescue CSV::MalformedCSVError => e
      raise InvalidFile, "The log file is not a valid CSV (#{e.message})"
    end

    # => { "pokernow player id" => { "name" =>, "hands" =>, ..., "biggest_pot" => chips } }
    def self.compute(messages)
      players = {}
      hand = nil

      player = lambda do |id, name|
        p = players[id] ||= COUNTERS.index_with(0).merge("name" => name, "biggest_pot" => 0)
        p["name"] = name
        p
      end
      once = lambda do |key, id|
        next false if hand[key].include?(id)
        hand[key] << id
        true
      end
      dealt_in = ->(p, id) { p["hands"] += 1 if once.call(:dealt, id) }

      messages.each do |msg|
        if msg.start_with?("-- starting hand")
          hand = { preflop: true, raises: 0, aggressor: nil, bet_open: false, collected: Hash.new(0) }
          %i[dealt vpip pfr preflop_fold three_bet_chance won].each { |k| hand[k] = [] }
          next
        end
        next unless hand

        if msg.start_with?("-- ending hand")
          hand = nil
        elsif msg.start_with?("Player stacks:")
          msg.scan(SEATED) { |name, id| dealt_in.call(player.call(id, name), id) }
        elsif msg.match?(/\A(flop|turn|river)\b/i)
          hand.merge!(preflop: false, bet_open: false, aggressor: nil)
        elsif (m = PLAYER.match(msg))
          name, id, rest = m.captures
          p = player.call(id, name)

          if (won = COLLECTED.match(rest))
            hand[:collected][id] += won[1].delete(",").to_f
            p["biggest_pot"] = [ p["biggest_pot"], hand[:collected][id] ].max
            p["hands_won"] += 1 if once.call(:won, id)
            next
          end

          kind = ACTION.match(rest)&.[](1)
          next unless kind

          dealt_in.call(p, id)
          aggressive = %w[bets raises].include?(kind)

          if hand[:preflop]
            if kind != "checks" && hand[:raises] == 1 && hand[:aggressor] != id && once.call(:three_bet_chance, id)
              p["three_bet_chances"] += 1
              p["three_bets"] += 1 if aggressive
            end
            p["preflop_folds"] += 1 if kind == "folds" && once.call(:preflop_fold, id)
            p["vpip"] += 1 if (kind == "calls" || aggressive) && once.call(:vpip, id)
            if aggressive
              p["pfr"] += 1 if once.call(:pfr, id)
              hand[:raises] += 1
              hand[:aggressor] = id
            end
          else
            facing = hand[:bet_open] && hand[:aggressor] != id
            p["faced_bets"] += 1 if facing && kind != "checks"
            p["folds_to_bet"] += 1 if facing && kind == "folds"
            p["passive_actions"] += 1 if kind == "calls"
            if aggressive
              p["aggressive_actions"] += 1
              hand[:bet_open] = true
              hand[:aggressor] = id
            end
          end
        end
      end

      players
    end

    # Adds up several games' counts; the biggest pot is the largest of them.
    def self.combine(list)
      list = list.compact
      return nil if list.empty?

      COUNTERS.index_with { |k| list.sum { |s| s[k].to_i } }
        .merge("biggest_pot" => list.map { |s| s["biggest_pot"].to_f }.max)
    end

    # Display strings for a set of counts.
    def self.summary(counts)
      pct = ->(n, d) { d.to_i.positive? ? "#{(100.0 * n / d).round}%" : "–" }
      aggressive, passive = counts.values_at("aggressive_actions", "passive_actions").map(&:to_i)

      {
        hands: counts["hands"].to_i,
        vpip: pct.(counts["vpip"], counts["hands"]),
        pfr: pct.(counts["pfr"], counts["hands"]),
        three_bet: pct.(counts["three_bets"], counts["three_bet_chances"]),
        fold_preflop: pct.(counts["preflop_folds"], counts["hands"]),
        fold_to_bet: pct.(counts["folds_to_bet"], counts["faced_bets"]),
        aggression: if passive.positive? then (aggressive.to_f / passive).round(1).to_s
                    elsif aggressive.positive? then "∞"
                    else "–"
                    end,
        hands_won: pct.(counts["hands_won"], counts["hands"])
      }
    end
  end
end
