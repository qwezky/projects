@echo off
rem ============================================================
rem  DSH client launcher (3.1.0+)
rem  - this window only runs checks, then starts the client with javaw
rem    and exits immediately => no lingering cmd window
rem  - debug: set DSH_DEBUG=1 before running to keep the console
rem  - logs: %~dp0dsh-client-launch.log (launch) ,
rem          %USERPROFILE%\.dsh-client.log (runtime log tab lines)
rem  - native crash: hs_err.log next to this file
rem
rem  Why goto instead of multi-line if (...) else (...) blocks:
rem  on some machines 3.0.9 wrote BOTH branch echoes into the log
rem  ("cef classpath enabled" AND "cef missing, plain mode"), i.e. the
rem  block parser picked both. goto-based flow takes exactly one path,
rem  and the log now carries exactly one mode line - easier to debug.
rem ============================================================
setlocal
cd /d "%~dp0"
set "HOME_DIR=%~dp0"
set "LOG=%~dp0dsh-client-launch.log"
echo ==== %DATE% %TIME% ==== > "%LOG%"

rem ---- locate java / javaw ----
set "JAVA="
if defined JAVA_HOME if exist "%JAVA_HOME%\bin\java.exe" set "JAVA=%JAVA_HOME%\bin\java.exe"
if not defined JAVA for /f "delims=" %%J in ('where java 2^>nul') do if not defined JAVA set "JAVA=%%J"
if not defined JAVA goto no_java

set "JAVAW=%JAVA:java.exe=javaw.exe%"
if not exist "%JAVAW%" set "JAVAW="
echo [i] java  : %JAVA%
echo [i] javaw : %JAVAW%
echo [i] java exe: %JAVA% >> "%LOG%"
"%JAVA%" -version >> "%LOG%" 2>&1

if not exist "%~dp0DshClient.jar" goto no_jar

rem ---- cef present? both jars are required ----
set "USE_CEF="
if exist "%~dp0cef\jcef-api-152.0.6.jar" goto check_maven
echo [i] cef jar missing: cef\jcef-api-152.0.6.jar >> "%LOG%"
goto cef_done

:check_maven
if exist "%~dp0cef\jcefmaven-152.0.6.jar" goto cef_ok
echo [i] cef jar missing: cef\jcefmaven-152.0.6.jar >> "%LOG%"
goto cef_done

:cef_ok
set "USE_CEF=1"
echo [i] cef found: jcef-api-152.0.6.jar + jcefmaven-152.0.6.jar >> "%LOG%"

:cef_done
if defined USE_CEF echo [i] mode: embedded browser >> "%LOG%"
if not defined USE_CEF echo [i] mode: plain (cef not found) >> "%LOG%"
if defined USE_CEF echo [i] mode  : embedded browser
if not defined USE_CEF echo [i] mode  : plain (cef not found)

set "CRASH=-XX:ErrorFile=%~dp0hs_err.log"

rem ---- debug mode: stay in console ----
if defined DSH_DEBUG goto debug_run

rem ---- normal mode: detach, close this window right away ----
rem switch out of this folder so the app does not lock it (CWD lock)
cd /d "%USERPROFILE%"
echo [i] starting client in background ...
if defined USE_CEF goto start_cef
if defined JAVAW goto start_plain_w
start "" "%JAVA%" %CRASH% -jar "%HOME_DIR%DshClient.jar" %*
goto launched

:start_plain_w
start "" "%JAVAW%" %CRASH% -jar "%HOME_DIR%DshClient.jar" %*
goto launched

:start_cef
if defined JAVAW goto start_cef_w
start "" "%JAVA%" %CRASH% -cp "%HOME_DIR%DshClient.jar;%HOME_DIR%cef;%HOME_DIR%cef\*" dev.example.dshclient.DshClient %*
goto launched

:start_cef_w
start "" "%JAVAW%" %CRASH% -cp "%HOME_DIR%DshClient.jar;%HOME_DIR%cef;%HOME_DIR%cef\*" dev.example.dshclient.DshClient %*
goto launched

:launched
echo [run] detached >> "%LOG%"
timeout /t 1 >nul
endlocal
exit

:debug_run
echo [i] DEBUG mode: console stays open
if defined USE_CEF goto debug_cef
"%JAVA%" %CRASH% -jar "%HOME_DIR%DshClient.jar" %*
set "RC=%ERRORLEVEL%"
goto debug_end

:debug_cef
"%JAVA%" %CRASH% -cp "%HOME_DIR%DshClient.jar;%HOME_DIR%cef;%HOME_DIR%cef\*" dev.example.dshclient.DshClient %*
set "RC=%ERRORLEVEL%"

:debug_end
echo [exit] code=%RC% >> "%LOG%"
pause
exit /b

:no_java
echo [X] Java not found.
echo     Install JDK 17+ : https://adoptium.net/temurin/releases/?version=17
echo     Or set JAVA_HOME to your JDK folder.
echo [X] java not found >> "%LOG%"
pause
exit /b 1

:no_jar
echo [X] DshClient.jar not found in this folder.
echo     Extract the whole zip first; do not copy only the jar.
echo [X] DshClient.jar missing >> "%LOG%"
pause
exit /b 2
