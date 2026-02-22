buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // ۱. ارتقا به نسخه‌های پایدارتر برای رفع هشدارهای فلاتر
        classpath("com.android.tools.build:gradle:8.6.0")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:1.9.24")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.buildDir = file("../build")

subprojects {
    project.buildDir = file("${rootProject.buildDir}/${project.name}")
}

subprojects {
    project.evaluationDependsOn(":app")

    // ۲. بخش طلایی: دستور اجباری به تمام پلاگین‌ها برای استفاده از نسخه‌های سازگار
    // این کد دقیقاً جلوی همان ارور "requires Android Gradle plugin 8.9.1" را می‌گیرد
    project.configurations.all {
        resolutionStrategy {
            force("androidx.core:core:1.15.0")
            force("androidx.core:core-ktx:1.15.0")
            force("androidx.browser:browser:1.8.0")
        }
    }
}

tasks.register("clean", Delete::class) {
    delete(rootProject.buildDir)
}