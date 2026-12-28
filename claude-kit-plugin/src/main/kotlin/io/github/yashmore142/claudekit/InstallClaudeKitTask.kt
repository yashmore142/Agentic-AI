package io.github.yashmore142.claudekit

import org.gradle.api.DefaultTask
import org.gradle.api.GradleException
import org.gradle.api.file.ArchiveOperations
import org.gradle.api.file.DirectoryProperty
import org.gradle.api.file.FileSystemOperations
import org.gradle.api.provider.Property
import org.gradle.api.tasks.Input
import org.gradle.api.tasks.Internal
import org.gradle.api.tasks.Optional
import org.gradle.api.tasks.TaskAction
import org.gradle.process.ExecOperations
import org.gradle.work.DisableCachingByDefault
import javax.inject.Inject

/** Unpacks the bundled kit and runs its `install-claude-kit.sh` against [targetDir]. */
@DisableCachingByDefault(because = "Writes into the project folder")
abstract class InstallClaudeKitTask @Inject constructor(
    private val execOperations: ExecOperations,
    private val fileSystemOperations: FileSystemOperations,
    private val archiveOperations: ArchiveOperations,
) : DefaultTask() {

    @get:Input
    @get:Optional
    abstract val variant: Property<String>

    @get:Internal
    abstract val targetDir: DirectoryProperty

    @TaskAction
    fun install() {
        val selectedVariant = variant.orNull
        if (selectedVariant != null && selectedVariant !in VARIANTS) {
            throw GradleException("claudeKit.variant must be one of $VARIANTS, but was \"$selectedVariant\"")
        }

        val zip = temporaryDir.resolve(KIT_ZIP)
        val resource = InstallClaudeKitTask::class.java.getResourceAsStream("/$KIT_ZIP")
            ?: throw GradleException("$KIT_ZIP is missing from the plugin")
        resource.use { input -> zip.outputStream().use { output -> input.copyTo(output) } }

        val kitDir = temporaryDir.resolve("kit")
        fileSystemOperations.sync {
            from(archiveOperations.zipTree(zip))
            into(kitDir)
        }

        val command = buildList {
            add("bash")
            add(kitDir.resolve("scripts/install-claude-kit.sh").path)
            add(targetDir.get().asFile.path)
            selectedVariant?.let { add("--$it") }
        }
        val result = execOperations.exec {
            commandLine(command)
            isIgnoreExitValue = true
        }
        if (result.exitValue != 0) {
            throw GradleException(
                "Claude kit installation failed (exit code ${result.exitValue}). If there is no error above, the " +
                    "script could not detect the app's namespace or rootProject.name.",
            )
        }
    }

    private companion object {
        const val KIT_ZIP = "claude-kit.zip"
        val VARIANTS = setOf("android", "kmp")
    }
}
