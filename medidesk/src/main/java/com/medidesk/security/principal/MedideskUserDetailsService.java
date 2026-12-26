package com.medidesk.security.principal;

import com.medidesk.identity.entity.User;
import com.medidesk.identity.repository.UserRepository;

import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;

@Service
public class MedideskUserDetailsService implements UserDetailsService {

    private final UserRepository userRepository;

    public MedideskUserDetailsService(UserRepository userRepository) {
        this.userRepository = userRepository;
    }

    @Override
    public UserDetails loadUserByUsername(String loginIdentifier)
            throws UsernameNotFoundException {

        User user = userRepository.findByLoginIdentifier(loginIdentifier)
                .orElseThrow(() -> new UsernameNotFoundException("User not found"));

        boolean accountLocked = user.getLockedUntil() != null
                && user.getLockedUntil().isAfter(LocalDateTime.now());

        return org.springframework.security.core.userdetails.User
                .withUsername(user.getLoginIdentifier())
                .password(user.getPasswordHash() == null
                        ? ""
                        : user.getPasswordHash())
                .roles(user.getRole().name())
                .disabled(user.getAccountStatus() != com.medidesk.identity.entity.AccountStatus.ACTIVE)
                .accountLocked(accountLocked)
                .build();
    }
}