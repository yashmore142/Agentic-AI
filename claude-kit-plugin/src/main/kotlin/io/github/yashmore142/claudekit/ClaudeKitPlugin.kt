package io.github.yashmore142.claudekit

import org.gradle.api.Plugin
import org.gradle.api.Project
import org.gradle.api.provider.Property

interface ClaudeKitExtension {
    /** "android" or "kmp". Leave unset to auto-detect. */
    val variant: Property<String>
}

class ClaudeKitPlugin : Plugin<Project> {
    override fun apply(project: Project) {
        val extension = project.extensions.create("claudeKit", ClaudeKitExtension::class.java)
        project.tasks.register("installClaudeKit", InstallClaudeKitTask::class.java) {
            group = "claude"
            description = "Copies the Claude Code kit into this project"
            variant.set(extension.variant)
            targetDir.set(project.rootProject.layout.projectDirectory)
        }
    }
}
