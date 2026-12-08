import Testing
@testable import vroidhub_swift

@Suite("PKCE")
struct PKCETests {
    @Test("RFC 7636 Appendix B S256 test vector")
    func rfc7636Vector() {
        let verifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
        let pkce = PKCE(codeVerifier: verifier)

        #expect(pkce.codeVerifier == verifier)
        #expect(pkce.codeChallenge == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        #expect(pkce.codeChallengeMethod == "S256")
    }

    @Test("Generated verifier respects RFC 7636 length and charset")
    func generatedVerifierBounds() {
        let allowed = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

        let shortClamped = PKCE.generate(length: 10)
        #expect(shortClamped.codeVerifier.count == 43)
        #expect(shortClamped.codeVerifier.allSatisfy { allowed.contains($0) })

        let longClamped = PKCE.generate(length: 256)
        #expect(longClamped.codeVerifier.count == 128)
        #expect(longClamped.codeVerifier.allSatisfy { allowed.contains($0) })

        let defaultPKCE = PKCE.generate()
        #expect(defaultPKCE.codeVerifier.count == 64)
        #expect(!defaultPKCE.codeChallenge.contains("="))
        #expect(!defaultPKCE.codeChallenge.contains("+"))
        #expect(!defaultPKCE.codeChallenge.contains("/"))
    }
}
