// OASiS FFX: Final Fantasy X as a real Android app, built from our own PC port (his disc recompiled) for his phone only. Never shared.
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories { google(); mavenCentral() }
}
rootProject.name = "OasisDeadlocked"
include(":app")
