package com.medidesk.security.listener;

import com.medidesk.identity.service.LoginAttemptService;

import org.springframework.context.event.EventListener;
import org.springframework.security.authentication.event.AuthenticationFailureBadCredentialsEvent;
import org.springframework.security.authentication.event.AuthenticationSuccessEvent;
import org.springframework.stereotype.Component;

@Component
public class AuthenticationEventListener {

    private final LoginAttemptService loginAttemptService;

    public AuthenticationEventListener(
            LoginAttemptService loginAttemptService) {
        this.loginAttemptService = loginAttemptService;
    }

    @EventListener
    public void handleAuthenticationFailure(
            AuthenticationFailureBadCredentialsEvent event) {

        String loginIdentifier = event.getAuthentication().getName();

        loginAttemptService.recordFailedLogin(loginIdentifier);
    }

    @EventListener
    public void handleAuthenticationSuccess(
            AuthenticationSuccessEvent event) {

        String loginIdentifier = event.getAuthentication().getName();

        loginAttemptService.recordSuccessfulLogin(loginIdentifier);
    }
}