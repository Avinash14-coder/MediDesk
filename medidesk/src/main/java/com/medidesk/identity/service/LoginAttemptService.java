package com.medidesk.identity.service;

import com.medidesk.identity.entity.User;
import com.medidesk.identity.repository.UserRepository;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

@Service
public class LoginAttemptService {

    private final UserRepository userRepository;

    public LoginAttemptService(UserRepository userRepository) {
        this.userRepository = userRepository;
    }

    @Transactional
    public void recordFailedLogin(String loginIdentifier) {

        User user = userRepository
                .findByLoginIdentifierForUpdate(loginIdentifier)
                .orElse(null);

        if (user == null) {
            return;
        }

        LocalDateTime now = LocalDateTime.now();

        // Reset attempts if the previous lockout has expired
        if (user.getLockedUntil() != null
                && !user.getLockedUntil().isAfter(now)) {

            user.setFailedLoginAttempts(0);
            user.setLockedUntil(null);
        }

        // Do not count attempts while the account is still locked
        if (user.getLockedUntil() != null
                && user.getLockedUntil().isAfter(now)) {
            return;
        }

        int attempts = user.getFailedLoginAttempts() + 1;

        user.setFailedLoginAttempts(attempts);

        // Lock account after five failed attempts
        if (attempts >= 5) {
            user.setLockedUntil(now.plusMinutes(15));
        }

        userRepository.save(user);
    }

    @Transactional
    public void recordSuccessfulLogin(String loginIdentifier) {

        User user = userRepository
                .findByLoginIdentifierForUpdate(loginIdentifier)
                .orElse(null);

        if (user == null) {
            return;
        }

        user.setFailedLoginAttempts(0);
        user.setLockedUntil(null);
        user.setLastLoginAt(LocalDateTime.now());

        userRepository.save(user);
    }
}