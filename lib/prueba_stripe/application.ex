defmodule PruebaStripe.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      PruebaStripeWeb.Telemetry,
      PruebaStripe.Repo,
      {DNSCluster, query: Application.get_env(:prueba_stripe, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: PruebaStripe.PubSub},
      PruebaStripeWeb.PaymentLinkStore,
      # Start a worker by calling: PruebaStripe.Worker.start_link(arg)
      # {PruebaStripe.Worker, arg},
      # Start to serve requests, typically the last entry
      PruebaStripeWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: PruebaStripe.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    PruebaStripeWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
