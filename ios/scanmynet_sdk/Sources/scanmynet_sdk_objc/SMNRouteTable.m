//
//  SMNRouteTable.m
//  ScanMyNet
//

#import "SMNRouteTable.h"

#include "route.h"
#include <sys/sysctl.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

/// Routing-table entries pad each socket address to a 4-byte boundary.
static size_t SMNRoundUp(size_t length) {
    return length > 0 ? (1 + ((length - 1) | (sizeof(uint32_t) - 1))) : sizeof(uint32_t);
}

@implementation SMNRouteTable

+ (NSString *)defaultGateway {
    int mib[6] = {CTL_NET, PF_ROUTE, 0, AF_INET, NET_RT_FLAGS, RTF_GATEWAY};

    size_t needed = 0;
    if (sysctl(mib, 6, NULL, &needed, NULL, 0) < 0 || needed == 0) {
        return nil;
    }

    char *buffer = malloc(needed);
    if (buffer == NULL) {
        return nil;
    }
    if (sysctl(mib, 6, buffer, &needed, NULL, 0) < 0) {
        free(buffer);
        return nil;
    }

    NSString *gateway = nil;
    char *cursor = buffer;
    char *end = buffer + needed;

    while (cursor < end) {
        struct rt_msghdr *header = (struct rt_msghdr *)cursor;
        // A zero-length message would not advance the cursor, so stop rather
        // than spin.
        if (header->rtm_msglen == 0) {
            break;
        }

        if (header->rtm_flags & RTF_GATEWAY) {
            // The socket addresses follow the header in RTAX order, each present
            // only if its bit is set in rtm_addrs, so they have to be walked in
            // order rather than indexed.
            char *socketAddress = cursor + sizeof(struct rt_msghdr);
            BOOL isDefaultRoute = NO;
            NSString *candidate = nil;

            for (int bit = 0; bit < RTAX_MAX; bit++) {
                if ((header->rtm_addrs & (1 << bit)) == 0) {
                    continue;
                }
                struct sockaddr *address = (struct sockaddr *)socketAddress;

                if (bit == RTAX_DST) {
                    // The default route is the one whose destination is 0.0.0.0.
                    struct sockaddr_in *destination = (struct sockaddr_in *)socketAddress;
                    isDefaultRoute = address->sa_family == AF_INET
                        && destination->sin_addr.s_addr == 0;
                    if (!isDefaultRoute) {
                        break;
                    }
                } else if (bit == RTAX_GATEWAY && address->sa_family == AF_INET) {
                    struct sockaddr_in *hop = (struct sockaddr_in *)socketAddress;
                    char text[INET_ADDRSTRLEN];
                    if (inet_ntop(AF_INET, &hop->sin_addr, text, INET_ADDRSTRLEN) != NULL) {
                        candidate = [NSString stringWithUTF8String:text];
                    }
                }

                socketAddress += SMNRoundUp(address->sa_len);
            }

            if (isDefaultRoute && candidate != nil) {
                gateway = candidate;
                break;
            }
        }

        cursor += header->rtm_msglen;
    }

    free(buffer);
    return gateway;
}

@end
