defmodule PruebaStripe.Repo do
  use Ecto.Repo,
    otp_app: :prueba_stripe,
    adapter: Ecto.Adapters.Postgres
end
