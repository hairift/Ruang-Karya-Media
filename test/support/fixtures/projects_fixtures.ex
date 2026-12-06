defmodule RuangKarya.ProjectsFixtures do
  @moduledoc """
  Pembantu pengujian untuk proyek dan peluang kolaborasi.
  """

  alias RuangKarya.{Collaborations, Projects}

  @doc "Membuat proyek milik pengguna."
  def project_fixture(user, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        title: "Proyek Contoh #{System.unique_integer([:positive])}",
        description: "Proyek untuk keperluan pengujian.",
        status: "in_progress",
        is_public: true
      })

    {:ok, project} = Projects.create_project(user, attrs)
    project
  end

  @doc "Membuat peluang kolaborasi pada sebuah proyek."
  def opportunity_fixture(user, project, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        title: "Butuh desainer antarmuka",
        description: "Mencari rekan untuk merapikan tampilan.",
        skills_needed: "desain, figma",
        status: "open"
      })

    {:ok, opportunity} = Collaborations.create_opportunity(user, project, attrs)
    opportunity
  end
end
