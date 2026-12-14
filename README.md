# docker-phpfpm

[![dockerhub](https://github.com/digrouz/docker-phpfpm/actions/workflows/dockerhub.yml/badge.svg)](https://github.com/digrouz/docker-phpfpm/actions/workflows/dockerhub.yml)
![Docker Pulls](https://img.shields.io/docker/pulls/digrouz/php-fpm)

Install php-fpm into a Linux container

![php](https://php.net/images/logo.php)

## Description

PHP-FPM (FastCGI Process Manager) is an alternative PHP FastCGI implementation with some additional features useful for sites of any size, especially busier sites.

These features include:

* Adaptive process spawning (NEW!)
* Basic statistics (ala Apache's mod_status) (NEW!)
* Advanced process management with graceful stop/start
* Ability to start workers with different uid/gid/chroot/environment and different php.ini (replaces safe_mode)
* Stdout & stderr logging
* Emergency restart in case of accidental opcode cache destruction
* Accelerated upload support
* Support for a "slowlog"
* Enhancements to FastCGI, such as fastcgi_finish_request() - a special function to finish request & flush all data while continuing to do something time-consuming (video converting, stats processing, etc.)
... and much more.

It was not designed with virtual hosting in mind (large amounts of pools) however it can be adapted for any usage model.

[Official Website](http://php.net/manual/en/install.fpm.php)

## Usage

    docker create --name=php-fpm \
      -v <path to webroot>:/var/www/html/default \
      -p 9000:9000 \
      -e UID=<UID default:12345> \
      -e GID=<GID default:12345> \
      -e AUTOUPGRADE=<0|1 default:0> \
      -e TZ=<timezone default:Europe/Brussels> \
      -e DOCKRELAY=<smtp relay> \
      -e DOCKMAIL=<mail address default:postmaster> \
      -e DOCKMAILDOMAIN=<originating mail domain> \
      digrouz/php-fpm

## Environment Variables

When you start the `php-fpm` image, you can adjust the configuration of the `php-fpm` instance by passing one or more environment variables on the `docker run` command line.

### `UID`

This variable is not mandatory and specifies the user id that will be set to run the application. It has default value `12345`.

### `GID`

This variable is not mandatory and specifies the group id that will be set to run the application. It has default value `12345`.

### `AUTOUPGRADE`

This variable is not mandatory and specifies if the container has to launch software update at startup or not. Valid values are `0` and `1`. It has default value `0`.

### `TZ`

This variable is not mandatory and specifies the timezone to be configured within the container and used by PHP. It has default value `Europe/Brussels`.

### `DOCKRELAY`

This variable is not mandatory and specifies the smtp relay that will be used to send email. Set it to enable mail notifications; if it is empty no mail is delivered.

### `DOCKMAIL`

This variable is not mandatory and specifies the mail that has to be used to send email. It has default value `postmaster` when `DOCKRELAY` is set.

### `DOCKMAILDOMAIN`

This variable is not mandatory and specifies the address where the mail appears to come from for user authentication.

## Notes

* This container is built using [s6-overlay](https://github.com/just-containers/s6-overlay)
* The php-fpm logs are stored in `/var/log/s6/services/phpfpm`
* The docker entrypoint can upgrade operating system at each startup. To enable this feature, just add `-e AUTOUPGRADE=1` at container creation.
* The PHP-FPM pool is configured in `/etc/php85/php-fpm.d/www.conf` (user, listen address, process manager settings) and PHP overrides live in `/etc/php85/conf.d/99-local.ini` (memory limits, upload size, `sendmail_path`, OPcache, APCu). Adjust them in the image source (`root/etc/php/`) rather than patching distro files at build time.
* `mail()` is routed through `ssmtp`; the relay configuration is generated at startup from `DOCKRELAY` / `DOCKMAIL` / `DOCKMAILDOMAIN`.
* The image is built for `amd64` only (inherited from the `digrouz/alpine-s6` base image).
* `composer` is available at `/usr/local/bin/composer` for package management inside the container.
