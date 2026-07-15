defmodule PruebaStripeWeb.PaymentLinkStore do
  @moduledoc """
  In-memory ETS-backed store for payment links created during the session.
  Survives across LiveView reconnects and across multiple browser tabs.
  Lost on application restart.
  """

  use GenServer

  @table :payment_links_store

  def start_link(_args) do
    GenServer.start_link(__MODULE__, [], name: __MODULE__)
  end

  @impl true
  def init(_args) do
    :ets.new(@table, [:set, :public, :named_table, read_concurrency: true])
    {:ok, %{}}
  end

  @doc """
  Inserts or replaces a payment link keyed by `link.id`.
  `link` is expected to be a map with at least `:id`, `:url`, `:type`, `:status`, `:created_at`.
  """
  def put(link) when is_map(link) and is_binary(link.id) do
    :ets.insert(@table, {link.id, link})
    :ok
  end

  @doc "Returns the link map for `id`, or `nil`."
  def get(id) when is_binary(id) do
    case :ets.lookup(@table, id) do
      [{^id, link}] -> link
      [] -> nil
    end
  end

  @doc "Returns every link in insertion order (oldest first)."
  def all do
    @table
    |> :ets.tab2list()
    |> Enum.map(&elem(&1, 1))
    |> Enum.sort_by(& &1.created_at, {:asc, DateTime})
  end

  @doc """
  Updates only the `:status` field of the link identified by `id`.
  No-op if the link does not exist.
  """
  def update_status(id, status) when is_binary(id) and is_binary(status) do
    case :ets.lookup(@table, id) do
      [{^id, link}] ->
        :ets.insert(@table, {id, %{link | status: status}})
        :ok

      [] ->
        :ok
    end
  end

  @doc "Test/dev helper: drops every row from the table."
  def clear do
    @table |> :ets.tab2list() |> Enum.each(&:ets.delete(@table, elem(&1, 0)))
    :ok
  end
end
