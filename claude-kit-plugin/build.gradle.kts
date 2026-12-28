plugins {
    `kotlin-dsl`
    id("com.gradle.plugin-publish") version "2.2.1"
}

group = "io.github.yashmore142"
version = "1.0.0"

kotlin {
    jvmToolchain(17)
}

gradlePlugin {
    website.set("https://github.com/yashmore142/Agentic-AI")
    vcsUrl.set("https://github.com/yashmore142/Agentic-AI.git")
    plugins.create("claudeKit") {
        id = "io.github.yashmore142.claude-kit"
        implementationClass = "io.github.yashmore142.claudekit.ClaudeKitPlugin"
        displayName = "Claude Kit for Android and KMP"
        description = "Installs Claude Code rules, skills, agents and docs into an Android or KMP project"
        tags.set(listOf("android", "kmp", "claude"))
    }
}

// The kit lives in the repository root; bundle it so the published plugin is self-contained.
val kitZip = tasks.register<Zip>("kitZip") {
    archiveFileName.set("claude-kit.zip")
    destinationDirectory.set(layout.buildDirectory.dir("kit"))
    from("..") {
        include("CLAUDE.md", ".editorconfig", "docs/**", ".claude/**", "scripts/**", "variants/**")
        exclude("**/settings.local.json", ".claude/state/**")
        // Feature specs belong to this project, not to the kit.
        exclude { it.path.startsWith("docs/features/") && it.name !in setOf("_TEMPLATE.md", "README.md") }
    }
}

tasks.processResources {
    from(kitZip)
}
