##################################################################################################################################
# whrandom v2.51 - (mostly) POSIX compliant random number generator using old or new improved Wichmann-Hill method.              #
# Handshake:                                                                                                                     #
# $WH_MIN contains the minimum value for the random number (default: 0).                                                         #
# $WH_MAX contains the maximum value for the random number. The limit is 4 billion. Using rejection sampling, the process will   #
#  slow down significantly if the max value exceeds 999999999 (see $WH_SCALE; default: 4000000000).                              #
# $WH_LOOP tells how many random numbers to be generated. Set it to 0 for an unlimited random number generation (default: 1).    #
# $WH_DEL contains the delimiter used to separate multiple values (default: \n (new line)).                                      #
# $WH_ALGO tells which algorithm will be used - WH_OLD, WH_OLD32, WH_NEW or WH_NEW64 (default: WH_OLD32).                        #
# $WH_SCALE sets the scaling mode if $WH_MIN and/or $WH_MAX is used. Leave empty to trigger the slower, but better rejection     #
#  sampling method. Set it to anything to trigger a simpler, but slightly faster rounding method (default: fast).                #
# Usage:                                                                                                                         #
# Simply call WH_RANDOM() to generate one or more random numbers. These numbers will be written to stdout.                       #
# The old Wichmann-Hill algorrithm requires 3, the new one 4 seeds each between 1 and 30000. By default, whrandom automatically  #
# creates 4 unique seeds. Alternatively, you can call WH_RANDOM() with up to 4 integers. They will be checked and exchanged with #
# automatically generated ones if they don't fit the needs. Note that if you use 4 fixed seeds whrandom will always create an    #
# identical chain of random numbers as long as you use the same seeds.                                                           #
##################################################################################################################################

WH_DEL="\n"
WH_SCALE=fast

WH_CHECK(){ # Checks if a value is given, if this value is a number and if it's between 1 and 30000. If so it returns that very
#             number and if not it generates a suitable one by calculating a checksum from current date-string.
# IN:  $1 should contain one or more integer between 1 and 30000. If WH_CHECK() is called without any argument it exits with empty
#       output. Empty positional parameters ($1, $2, etc) are still considered as argument.
# OUT: $WH_SEEDS carries a string with one or more valid values each separated by a space which are then printed to stdout.
	unset WH_INI WH_SEEDS
	for WH_ARG in "$@"; do
		if [ -n "${WH_ARG##*[!0-9]*}" ] && [ ${#WH_ARG} -le 5 ] && [ $WH_ARG -gt 0 ] && [ $WH_ARG -le 30000 ]; then
			WH_SEEDS="${WH_SEEDS:+$WH_SEEDS }$((${WH_ARG#${WH_ARG%%[1-9]*}}))"
		else # 1st run: get date string. Every other run: rotate left, get hash & modulo 30000 to narrow it down to required range.
			[ -z "$WH_INI" ] && WH_INI=$(date) || WH_INI=${WH_INI#?}${WH_INI%"${WH_INI#?}"}
			WH_SEEDS="${WH_SEEDS:+$WH_SEEDS }$(($(printf '%s' "$WH_INI" | cksum | cut -d" " -f1)%30000+1))"
		fi
	done
	printf '%s' "$WH_SEEDS"
}

WH_OLD(){ # generates a random number using the older 16bit integer based algorithm.
# IN:  $WH_S1, $WH_S2 & $WH_S3 contain the values (seeds) needed by the algorithm for computation.
# OUT: $WH_RND contains the random number to be handed over to the core function for further operations.
	[ $((WH_S1=171*($WH_S1%177)-2*($WH_S1/177))) -lt 0 ] && WH_S1=$(($WH_S1+30269))
	[ $((WH_S2=172*($WH_S2%176)-35*($WH_S2/176))) -lt 0 ] && WH_S2=$(($WH_S2+30307))
	[ $((WH_S3=170*($WH_S3%178)-63*($WH_S3/178))) -lt 0 ] && WH_S3=$(($WH_S3+30323))
	WH_RND=$(($WH_S1*1000000000/30269+$WH_S2*1000000000/30307+$WH_S3*1000000000/30323))
}

WH_OLD32(){ # same result as WH_OLD(), but uses 32bit integer based algorithm with less steps & thus being slightly faster.
	WH_S1=$((171*$WH_S1%30269))
	WH_S2=$((172*$WH_S2%30307))
	WH_S3=$((170*$WH_S3%30323))
	WH_RND=$(($WH_S1*1000000000/30269+$WH_S2*1000000000/30307+$WH_S3*1000000000/30323))
}

WH_NEW(){ # generates a random number using the newer 32bit integer based algorithm.
# IN:  $WH_S1, $WH_S2, $WH_S3 & $WH_S4 contain the values (seeds) needed by the algorithm for computation.
# OUT: $WH_RND contains the random number to be handed over to the core function for further operations.
	[ $((WH_S1=11600*($WH_S1%185127)-10379*($WH_S1/185127))) -lt 0 ] && WH_S1=$(($WH_S1+2147483579))
	[ $((WH_S2=47003*($WH_S2%45688)-10479*($WH_S2/45688))) -lt 0 ] && WH_S2=$(($WH_S2+2147483543))
	[ $((WH_S3=23000*($WH_S3%93368)-19423*($WH_S3/93368))) -lt 0 ] && WH_S3=$(($WH_S3+2147483423))
	[ $((WH_S4=33000*($WH_S4%65075)-8123*($WH_S4/65075))) -lt 0 ] && WH_S4=$(($WH_S4+2147483123))
	WH_RND=$(($WH_S1*1000000000/2147483579+$WH_S2*1000000000/2147483543+$WH_S3*1000000000/2147483423+$WH_S4*1000000000/2147483123))
}

WH_NEW64(){ # same result as WH_NEW(), but uses 64bit integer based algorithm with less steps & thus being slightly faster.
	WH_S1=$((11600*$WH_S1%2147483579))
	WH_S2=$((47003*$WH_S2%2147483543))
	WH_S3=$((23000*$WH_S3%2147483423))
	WH_S4=$((33000*$WH_S4%2147483123))
	WH_RND=$(($WH_S1*1000000000/2147483579+$WH_S2*1000000000/2147483543+$WH_S3*1000000000/2147483423+$WH_S4*1000000000/2147483123))
}

WH_RANDOM(){ # core function: prepares seeds and generates the output.
# IN:  $1, $2, $3 and $4 may contain integers between 1 and 30000 to be used as seeds. These values will be checked and - if not
#       suitable - replaced with auto generated ones.
#      $WH_LOOP tells how many numbers will be generated. Set it to 0 to generate a never ending chain of random numbers.
#       Must not exceed 999999999999999999 (10^18-1).
#      $WH_RND contains the random number which was handed over by the algorithm for further operations.
#      $WH_MIN contains the minimum value which will not be underrun by the random number.
#      $WH_MAX contains the maximum value which will not be exceeded by the random number.
#      $WH_ALGO sets one of the four algorithms: WH_OLD, WH_OLD32, WH_NEW & WH_NEW64. Anything else will set the default WH_OLD32.
#      $WH_DEL contains the delimiter which is placed after each value.
#      $WH_SCALE tells which method is used to scale the random number. If left empty, rejection sampling is used which is slower, but
#       with better diffusion & no bias. If set to anything, it uses a slightly faster rounding method with a little worse diffusion.
#       If $WH_MIN & $WH_MAX are set to their default values (=maximum range) no scaling is applied at all.
# OUT: $WH_SEEDS contains the original seeds used for the 1st iteration.
#      $WH_RNG is the range from $WH_MIN to $WH_MAX.
#      $WH_LMT is the largest multiple of $WH_RNG which is still < or = 1000000000.
#      $WH_LO contains the lower block (everything below 1000000000 if $WH_MAX exceeds 999999999).
#      $WH_HI contains the block index to decide which range above 999999999 is used in addition to $WH_LO.
#      $WH_RND contains the current random number
#      Also prints the random numbers with delimiter appended to stdout.
	[ -z "${WH_LOOP##*[!0-9]*}" ] || [ ${#WH_LOOP} -gt 18 ] && WH_LOOP=2 || WH_LOOP=$(($WH_LOOP+($WH_LOOP!=0)))
	[ -z "${WH_MAX##*[!0-9]*}" ] || [ ${#WH_MAX} -gt 10 ] || [ $WH_MAX -le 0 ] || [ $WH_MAX -gt 4000000000 ] && WH_MAX=4000000000
	[ -z "${WH_MIN##*[!0-9]*}" ] || [ ${#WH_MIN} -gt 10 ] || [ $WH_MIN -le 0 ] || [ $WH_MIN -ge $WH_MAX ] && WH_MIN=0
	case $WH_ALGO in
		WH_OLD|WH_OLD32|WH_NEW|WH_NEW64);;
		*) WH_ALGO=WH_OLD32;;
	esac
	set -- $(WH_CHECK "$1" "$2" "$3" "$4")
	WH_SEEDS=${WH_S1=$1}\ ${WH_S2=$2}\ ${WH_S3=$3}\ ${WH_S4=$4}
	while [ $((WH_LOOP=$WH_LOOP-1)) -ne 0 ]; do
		$WH_ALGO
		if [ $(($WH_MAX-$WH_MIN)) -eq 4000000000 ]; then
			printf "%d%b" $WH_RND "$WH_DEL"
		elif [ -z $WH_SCALE ]; then
			if [ $((WH_RNG=$WH_MAX-$WH_MIN+1)) -gt 1000000000 ]; then
				WH_LO=$(($WH_RND%1000000000))
				$WH_ALGO
				WH_HI=$(($WH_RND%(($WH_RNG+999999999)/1000000000)))
				[ $((WH_RND=$WH_HI*1000000000+$WH_LO)) -lt $WH_RNG ] && printf "%d%b" "$(($WH_RND+$WH_MIN))" "$WH_DEL" || WH_LOOP=$(($WH_LOOP+1))
			else
				WH_LMT=$((1000000000/$WH_RNG*$WH_RNG))
				[ $((WH_RND=$WH_RND%1000000000)) -lt $WH_LMT ] && printf "%d%b" "$(($WH_RND%$WH_RNG+$WH_MIN))" "$WH_DEL" || WH_LOOP=$(($WH_LOOP+1))
			fi
		else
			printf "%d%b" "$(((($WH_RND%1000000000*($WH_MAX-$WH_MIN)+555555555)/1000000000)+$WH_MIN))" "$WH_DEL"
		fi
	done
	unset WH_S1 WH_S2 WH_S3 WH_S4 WH_MIN WH_MAX WH_LOOP
}
