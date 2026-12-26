package com.medidesk.security;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.security.crypto.password.PasswordEncoder;

@SpringBootTest
class PasswordEncoderTest {

    @Autowired
    private PasswordEncoder passwordEncoder;

    @Test
    void generatePasswordHash() {

        String rawPassword = "MediDesk@Test123";

        String encodedPassword = passwordEncoder.encode(rawPassword);

        System.out.println("BCrypt Hash: " + encodedPassword);

        System.out.println(
                "Password Match: "
                        + passwordEncoder.matches(
                                rawPassword, encodedPassword));
    }
}