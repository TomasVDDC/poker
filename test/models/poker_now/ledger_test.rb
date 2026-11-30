require "test_helper"

class PokerNow::LedgerTest < ActiveSupport::TestCase
  test "adds up a player's stints at the table" do
    ledger = PokerNow::Ledger.parse(file_fixture("pokernow_ledger.csv").read)

    assert_equal({ name: "villain", buy_in: BigDecimal("1500"), net: BigDecimal("150") }, ledger["j-teXfU_4P"])
    assert_equal 0, ledger.values.sum { |p| p[:net] }
  end

  test "rejects a file without the ledger columns" do
    assert_raises(PokerNow::InvalidFile) { PokerNow::Ledger.parse("entry,at,order\nx,y,1\n") }
  end
end
