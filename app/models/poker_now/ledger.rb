require "csv"

module PokerNow
  # PokerNow's ledger export (Log / Ledger -> Ledger -> Download): one row per
  # stint at the table, in chips. A player who left and came back has several rows.
  module Ledger
    REQUIRED = %w[player_nickname player_id buy_in net].freeze

    # => { "pokernow player id" => { name:, buy_in:, net: } }, chips summed over stints.
    def self.parse(text)
      rows = CSV.parse(text.to_s.delete_prefix("﻿"), headers: true)
      missing = REQUIRED - rows.headers.compact
      raise InvalidFile, "The ledger file is missing #{missing.join(', ')}" if missing.any?

      rows.each_with_object({}) do |row, players|
        id = row["player_id"].to_s.strip
        next if id.empty?

        player = players[id] ||= { name: nil, buy_in: BigDecimal("0"), net: BigDecimal("0") }
        player[:name] = row["player_nickname"].to_s.strip
        player[:buy_in] += chips(row["buy_in"])
        player[:net] += chips(row["net"])
      end
    rescue CSV::MalformedCSVError => e
      raise InvalidFile, "The ledger file is not a valid CSV (#{e.message})"
    end

    def self.chips(value)
      BigDecimal(value.to_s.delete(",").strip.presence || "0")
    rescue ArgumentError
      raise InvalidFile, "The ledger file has a non-numeric amount: #{value.inspect}"
    end
  end
end
